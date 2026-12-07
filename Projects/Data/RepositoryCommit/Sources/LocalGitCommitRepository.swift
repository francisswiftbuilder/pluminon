import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryCommitInterface
import DomainRepositoryCommitInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitCommitRepository: GitCommitRepository, GitCommitRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestCommit(
		subject: String,
		body: String,
		amending branch: GitBranch? = nil,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let message = body.isEmpty ? subject : "\(subject)\n\n\(body)"
			if let branch {
				try await requestCheckedAmend(
					["--file", "-"], expecting: branch, at: repositoryURL, message: message)
				return
			}
			_ = try await runner.requestRun(
				arguments: ["commit", "--file", "-"],
				at: repositoryURL,
				standardInput: message
			)
		}
	}

	public func requestAmendWithoutEditingMessage(expecting branch: GitBranch, at repositoryURL: URL)
		async throws
	{
		try await commands.requestMutation(at: repositoryURL) {
			try await requestCheckedAmend(["--no-edit"], expecting: branch, at: repositoryURL)
		}
	}

	private func requestCheckedAmend(
		_ options: [String], expecting branch: GitBranch, at repositoryURL: URL, message: String? = nil
	) async throws {
		try await commands.requestEnsureIdle(at: repositoryURL)
		try await commands.requestValidateCurrentBranch(branch, at: repositoryURL)
		let hook = "pluminon-amend-\(UUID().uuidString)"
		// The prepared transaction exposes the actual locked ref and old object ID. A checkout
		// to another branch at the same commit must not redirect the amend.
		let script = #"""
			[ "$PPID" = "$PLUMINON_PARENT_PROCESS_IDENTIFIER" ] && [ "$3" = prepared ] || exit 0
			while IFS=' ' read -r previous next reference; do
			  case "$reference" in
			    HEAD) reference=$(git symbolic-ref --quiet HEAD) || reference= ;;
			    refs/heads/*) ;;
			    *) continue ;;
			  esac
			  if [ "$reference" != "$1" ] || [ "$previous" != "$2" ]; then
			    printf '%s\n' 'The current branch or HEAD changed. Review the last commit and try again.' >&2
			    exit 1
			  fi
			done
			"""#
		func quoted(_ value: String) -> String {
			"'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
		}
		let command =
			"exec /bin/sh -c \(quoted(script)) pluminon-amend \(quoted("refs/heads/" + branch.name)) \(quoted(branch.hash))"
		let config = [
			"-c", "hook.\(hook).event=reference-transaction", "-c", "hook.\(hook).command=\(command)",
		]
		let hooks = try await runner.requestRun(
			arguments: config + ["hook", "list", "-z", "reference-transaction"],
			at: repositoryURL, acceptedTerminationStatuses: [0, 1, 129])
		guard hooks.standardOutput.split(separator: "\0").contains(Substring(hook)) else {
			throw GitRepositoryError.commandFailed(
				"The Git runtime could not verify the amend target. Update Pluminon and retry.")
		}
		_ = try await runner.requestRun(
			arguments: config + ["commit", "--amend"] + options,
			at: repositoryURL, standardInput: message, environment: commands.operationEnvironment)
	}
}

extension LocalGitCommitRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitCommitRepository {
		Self(runner: runner)
	}
}
