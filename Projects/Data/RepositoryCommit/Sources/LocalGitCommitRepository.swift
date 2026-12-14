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
		review: RepositorySnapshot.CommitReview? = nil, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let message = body.isEmpty ? subject : "\(subject)\n\n\(body)"
			try await requestCheckedCommit(
				["--file", "-"], amending: branch, review: review,
				at: repositoryURL, message: message)
		}
	}

	public func requestAmendWithoutEditingMessage(
		expecting branch: GitBranch, review: RepositorySnapshot.CommitReview? = nil,
		at repositoryURL: URL
	)
		async throws
	{
		try await commands.requestMutation(at: repositoryURL) {
			try await requestCheckedCommit(
				["--no-edit"], amending: branch, review: review, at: repositoryURL)
		}
	}

	private func requestCheckedCommit(
		_ options: [String], amending branch: GitBranch?, review: RepositorySnapshot.CommitReview?,
		at repositoryURL: URL, message: String? = nil
	) async throws {
		if let branch {
			try await commands.requestEnsureIdle(at: repositoryURL)
			try await commands.requestValidateCurrentBranch(branch, at: repositoryURL)
		}
		let reference: String
		let previous: String
		let tree: String
		if let review {
			let changed = GitRepositoryError.commandFailed(
				"The branch, HEAD or index has changed. Review the changes before committing.")
			guard let reviewedReference = review.branchReference else { throw changed }
			tree = try await runner.requestRun(arguments: ["write-tree"], at: repositoryURL)
				.standardOutput.trimmingCharacters(in: .newlines)
			let current = try await commands.worktree.requestReviewedState(at: repositoryURL)
			guard current.review == review, !current.state.hasConflicts, !tree.isEmpty else {
				throw changed
			}
			reference = reviewedReference
			previous = review.headHash ?? String(repeating: "0", count: tree.count)
		} else if let branch {
			reference = "refs/heads/" + branch.name
			previous = branch.hash
			tree = ""
		} else {
			_ = try await runner.requestRun(
				arguments: ["commit"] + options, at: repositoryURL,
				standardInput: message)
			return
		}
		let hook = "pluminon-amend-\(UUID().uuidString)"
		// The prepared transaction exposes the actual locked ref and old object ID. A checkout
		// to another branch at the same commit must not redirect the amend.
		let script = #"""
			[ "$PPID" = "$PLUMINON_PARENT_PROCESS_IDENTIFIER" ] && [ "$4" = prepared ] || exit 0
			while IFS=' ' read -r previous next reference; do
			  case "$reference" in
			    HEAD) reference=$(git symbolic-ref --quiet HEAD) || reference= ;;
			    refs/heads/*) ;;
			    *) continue ;;
			  esac
			  if [ -n "$3" ] && [ "$(git rev-parse --verify "$next^{tree}")" != "$3" ]; then
			    printf '%s\n' 'The index has changed. Review the staged files before committing.' >&2
			    exit 1
			  fi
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
			"exec /bin/sh -c \(quoted(script)) pluminon-amend \(quoted(reference)) \(quoted(previous)) \(quoted(tree))"
		let config = [
			"-c", "hook.\(hook).event=reference-transaction", "-c", "hook.\(hook).command=\(command)",
		]
		let hooks = try await runner.requestRun(
			arguments: config + ["hook", "list", "-z", "reference-transaction"],
			at: repositoryURL, acceptedTerminationStatuses: [0, 1, 129])
		guard hooks.standardOutput.split(separator: "\0").contains(Substring(hook)) else {
			throw GitRepositoryError.commandFailed(
				"The Git runtime could not verify the commit target. Update Pluminon and retry.")
		}
		_ = try await runner.requestRun(
			arguments: config + ["commit"] + (branch == nil ? [] : ["--amend"]) + options,
			at: repositoryURL, standardInput: message, environment: commands.operationEnvironment)
	}
}

extension LocalGitCommitRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitCommitRepository {
		Self(runner: runner)
	}
}
