import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryStashesInterface
import DomainRepositoryStashesInterface
import Foundation
import SharedGitDiffInterface
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitStashesRepository: GitStashesRepository, GitStashesRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var untrackedFileProtection: GitUntrackedFileProtection {
		commands.untrackedFileProtection
	}

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestStashDiff(
		for stash: GitStash,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		let hash = try await requestStashHash(stash.hash, at: repositoryURL)
		return try await runner.requestRun(
			arguments: [
				"stash", "show", "--include-untracked", "--patch", "--no-color", "--find-renames",
			] + commands.diffOptionArguments(options) + ["--", hash],
			at: repositoryURL
		).standardOutput
	}

	public func requestStashImageDiff(
		for stash: GitStash,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		let hash = try await requestStashHash(stash.hash, at: repositoryURL)
		async let before = commands.requestBlobData(
			revision: "\(hash)^1",
			path: previousPath ?? path,
			at: repositoryURL
		)
		let trackedAfter = try await commands.requestBlobData(
			revision: hash,
			path: path,
			at: repositoryURL
		)
		let after: Data?
		if let trackedAfter {
			after = trackedAfter
		} else {
			after = try await commands.requestBlobData(
				revision: "\(hash)^3",
				path: path,
				at: repositoryURL
			)
		}
		return try await GitImageDiff(before: before, after: after)
	}

	@discardableResult public func requestCreateStash(
		message: String,
		includeUntracked: Bool = true,
		at repositoryURL: URL
	) async throws -> RepositoryStashOutcome {
		return try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let changes = try await commands.requestWorkingTreeChanges(at: repositoryURL)
			guard
				changes.contains(where: {
					includeUntracked || $0.isStaged || $0.workingTreeState != .untracked
				})
			else { return .nothingToSave }
			let before = try await commands.requestStashes(at: repositoryURL)
			var arguments = ["stash", "push"]
			if includeUntracked {
				arguments.append("--include-untracked")
			}
			if !message.isEmpty {
				arguments.append(contentsOf: ["--message", message])
			}
			let outcome = try await requestStashMutation(arguments: arguments, at: repositoryURL)
			guard outcome == .completed else { return outcome }
			let after = try await commands.requestStashes(at: repositoryURL)
			return after.count > before.count || after.first?.hash != before.first?.hash
				? .completed : .nothingToSave
		}
	}

	@discardableResult public func requestApplyStash(
		_ stash: GitStash, restoreIndex: Bool = true, at repositoryURL: URL
	)
		async throws -> RepositoryStashOutcome
	{
		return try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let current = try await requestCurrentStash(stash, at: repositoryURL)
			return try await requestStashApplication(
				current, restoreIndex: restoreIndex, at: repositoryURL)
		}
	}

	@discardableResult public func requestPopStash(
		_ stash: GitStash, restoreIndex: Bool = true, at repositoryURL: URL
	)
		async throws -> RepositoryStashOutcome
	{
		return try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let directory = try await requestStashDirectory(at: repositoryURL)
			let current = try await requestCurrentStash(stash, at: repositoryURL)
			let outcome = try await requestStashApplication(
				current, restoreIndex: restoreIndex, at: repositoryURL)
			guard outcome == .completed else { return outcome }
			do {
				return try await requestDropStashEntry(current, in: directory, at: repositoryURL)
			} catch is CancellationError {
				throw CancellationError()
			} catch {
				return .failed(
					"The stash was applied, but its removal could not finish. \(error.localizedDescription)")
			}
		}
	}

	@discardableResult public func requestDropStash(_ stash: GitStash, at repositoryURL: URL)
		async throws -> RepositoryStashOutcome
	{
		return try await commands.requestMutation(at: repositoryURL) {
			let directory = try await requestStashDirectory(at: repositoryURL)
			return try await requestDropStashEntry(stash, in: directory, at: repositoryURL)
		}
	}

	private func requestStashDirectory(at repositoryURL: URL) async throws -> URL {
		let format = try await runner.requestRun(
			arguments: ["rev-parse", "--show-ref-format"], at: repositoryURL)
		guard format.standardOutput.trimmingCharacters(in: .newlines) == "files" else {
			throw GitRepositoryError.commandFailed(
				"Safe stash deletion requires Git's files reference format. The stash was kept.")
		}
		let directory = try await runner.requestRun(
			arguments: ["rev-parse", "--path-format=absolute", "--git-common-dir"], at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		return URL(fileURLWithPath: directory)
	}

	private func requestDropStashEntry(_ stash: GitStash, in directory: URL, at repositoryURL: URL)
		async throws -> RepositoryStashOutcome
	{
		let editor = try GitStashReflogTransaction(gitDirectory: directory)
		let current = try await requestCurrentStash(stash, at: repositoryURL)
		_ = try await runner.requestRun(
			arguments: ["update-ref", "refs/pluminon/stash-recovery/\(stash.hash)", stash.hash],
			at: repositoryURL)
		try Task.checkCancellation()
		try editor.drop(current)
		return .completed
	}

	private func requestStashHash(_ hash: String, at repositoryURL: URL) async throws -> String {
		let resolved = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--end-of-options", "\(hash)^{commit}"],
			at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		guard resolved == hash else { throw GitRepositoryError.invalidOutput }
		return resolved
	}

	private func requestCurrentStash(_ stash: GitStash, at repositoryURL: URL) async throws
		-> GitStash
	{
		let candidates = try await commands.requestStashes(at: repositoryURL).filter {
			$0.hash == stash.hash && $0.subject == stash.subject
		}
		guard
			let current = candidates.first(where: { $0.reference == stash.reference })
				?? (candidates.count == 1 ? candidates.first : nil)
		else {
			throw GitRepositoryError.commandFailed(
				"The stash list has changed. Refresh and select the stash again.")
		}
		let actual = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--end-of-options", "\(current.reference)^{commit}"],
			at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		guard actual == stash.hash else {
			throw GitRepositoryError.commandFailed(
				"The stash list has changed. Refresh and select the stash again.")
		}
		return current
	}

	private func requestStashMutation(
		arguments: [String], at repositoryURL: URL, reportsConflicts: Bool = false
	) async throws
		-> RepositoryStashOutcome
	{
		do {
			_ = try await runner.requestRun(arguments: arguments, at: repositoryURL)
			return .completed
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			let state =
				reportsConflicts ? try? await commands.requestOperationState(at: repositoryURL) : nil
			try Task.checkCancellation()
			return state?.hasConflicts == true ? .conflicted : .failed(error.localizedDescription)
		}
	}

	private func requestStashApplication(_ stash: GitStash, restoreIndex: Bool, at repositoryURL: URL)
		async throws -> RepositoryStashOutcome
	{
		try await untrackedFileProtection.checkStashApplication(
			stash, restoreIndex: restoreIndex, at: repositoryURL)
		let arguments = ["stash", "apply", restoreIndex ? "--index" : "--no-index", "--", stash.hash]
		return try await requestStashMutation(
			arguments: arguments, at: repositoryURL, reportsConflicts: true)
	}
}

extension LocalGitStashesRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitStashesRepository {
		Self(runner: runner)
	}
}
