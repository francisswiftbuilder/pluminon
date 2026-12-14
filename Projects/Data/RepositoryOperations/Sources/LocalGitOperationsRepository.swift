import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryOperationsInterface
import DomainRepositoryOperationsInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitOperationsRepository: GitOperationsRepository, GitOperationsRepositoryFactory
{
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var untrackedFileProtection: GitUntrackedFileProtection {
		commands.untrackedFileProtection
	}

	public init(
		runner: any GitCommandRunning,
		archiveDiscardedFiles: @escaping @Sendable (URL) throws -> Void = {
			try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
		}
	) {
		commands = GitRepositoryCommands(runner: runner, archiveDiscardedFiles: archiveDiscardedFiles)
	}

	public func requestMergeBranch(
		named name: String, expecting currentBranch: GitBranch, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestValidateCurrentBranch(currentBranch, at: repositoryURL)
			try await commands.requestMerge(reference: "refs/heads/\(name)", at: repositoryURL)
		}
	}

	public func requestRebase(
		onto branchName: String, expecting currentBranch: GitBranch, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(
				branchName, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestValidateCurrentBranch(currentBranch, at: repositoryURL)
			try await commands.requestRebase(reference: "refs/heads/\(branchName)", at: repositoryURL)
		}
	}

	public func requestCherryPick(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let commit = try await commands.requestCommitObject(commitHash, at: repositoryURL)
			try await untrackedFileProtection.checkPick(
				commit, parent: mainline, reverting: false, at: repositoryURL)
			var arguments = ["cherry-pick"]
			if let mainline {
				arguments.append(contentsOf: ["--mainline", String(mainline)])
			}
			arguments.append(commit)
			try await commands.requestOperationStart(
				arguments: arguments,
				expectedOperation: .cherryPick,
				at: repositoryURL
			)
		}
	}

	public func requestRevert(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let commit = try await commands.requestCommitObject(commitHash, at: repositoryURL)
			try await untrackedFileProtection.checkPick(
				commit, parent: mainline, reverting: true, at: repositoryURL)
			var arguments = ["revert", "--no-edit"]
			if let mainline {
				arguments.append(contentsOf: ["--mainline", String(mainline)])
			}
			arguments.append(commit)
			try await commands.requestOperationStart(
				arguments: arguments,
				expectedOperation: .revert,
				at: repositoryURL
			)
		}
	}

	public func requestPerformOperationAction(
		_ action: RepositoryOperationAction,
		for operation: RepositoryOperationKind,
		expecting reviewed: RepositoryOperation? = nil,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let before = try await commands.requestOperationState(at: repositoryURL)
			guard before.operation?.kind == operation, reviewed == nil || reviewed == before.operation
			else {
				throw GitRepositoryError.commandFailed("The Git operation changed. Refresh and try again.")
			}
			let command: String
			switch operation {
			case .merge:
				command = "merge"
			case .rebase:
				command = "rebase"
			case .applyMailbox:
				command = "am"
			case .cherryPick:
				command = "cherry-pick"
			case .revert:
				command = "revert"
			}
			let option: String
			switch action {
			case .continue:
				option = "--continue"
			case .skip:
				guard operation != .merge else {
					throw GitRepositoryError.commandFailed("Merge cannot skip a commit.")
				}
				option = "--skip"
			case .abort:
				option = "--abort"
			}
			try await untrackedFileProtection.checkOperationAction(
				action, for: operation, at: repositoryURL)
			guard
				try await commands.requestOperationState(at: repositoryURL).operation == before.operation
			else {
				throw GitRepositoryError.commandFailed("The Git operation changed. Review it again.")
			}
			do {
				_ = try await runner.requestRun(
					arguments: [command, option],
					at: repositoryURL,
					environment: commands.operationEnvironment, allowsLFSDownloads: true
				)
			} catch is CancellationError {
				throw CancellationError()
			} catch {
				let state = try? await commands.requestOperationState(at: repositoryURL)
				guard action != .abort, let state, state.hasConflicts,
					state.operation?.kind == operation,
					state.conflicts != before.conflicts || state.operation != before.operation
				else {
					throw error
				}
			}
		}
	}

	public func requestReset(
		to commitHash: String,
		mode: GitResetMode,
		expecting context: GitResetContext,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let state = try await commands.requestOperationState(at: repositoryURL)
			guard state.isIdle, !state.isDetached else {
				throw GitRepositoryError.commandFailed(
					"Reset is unavailable while HEAD is detached or an operation is in progress."
				)
			}
			try await requestValidateResetContext(context, at: repositoryURL)
			let target = try await runner.requestRun(
				arguments: ["rev-parse", "--verify", "--end-of-options", "\(commitHash)^{commit}"],
				at: repositoryURL
			).standardOutput.trimmingCharacters(in: .newlines)
			if mode == .hard {
				try await untrackedFileProtection.checkHardReset(from: target, at: repositoryURL)
				try await requestHardReset(to: target, expecting: context, at: repositoryURL)
				return
			}
			try await requestValidateResetContext(context, at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: ["reset", "--\(mode.rawValue)", target, "--"],
				at: repositoryURL
			)
		}
	}

	private func requestHardReset(
		to target: String, expecting context: GitResetContext, at repositoryURL: URL
	) async throws {
		let root = try await commands.requestRepositoryRoot(at: repositoryURL).resolvingSymlinksInPath()
		let index = try await GitCommitIndexTransaction(indexURL: commands.requestIndexURL(at: root))
		let environment = ["GIT_INDEX_FILE": index.temporaryIndexURL.path]
		let before = try await resetIndexEntries(at: root)
		_ = try await runner.requestRun(
			arguments: ["read-tree", target], at: root, environment: environment)
		let after = try await resetIndexEntries(at: root, environment: environment)
		let excluded = try await requestSparseResetPaths(
			Set(after.keys), at: root, environment: environment)
		let dirty = try await runner.requestRun(
			arguments: ["diff-files", "--name-only", "-z", "--ignore-submodules=all"], at: root
		)
		.standardOutput.split(separator: "\0").map(String.init)
		let changedPaths = Set(before.keys).union(after.keys).filter { before[$0] != after[$0] }
		let paths = Set(changedPaths).union(dirty)
		let captures = paths.filter { path in
			before[path].map { !$0.hasPrefix("S ") && !$0.dropFirst(2).hasPrefix("160000 ") } == true
		}.sorted()
		let replacements = paths.filter { path in
			!excluded.contains(path) && after[path].map { !$0.dropFirst(2).hasPrefix("160000 ") } == true
		}.sorted()
		let transaction = try await commands.makeDiscardTransaction(at: root)
		if !replacements.isEmpty {
			_ = try await runner.requestRun(
				arguments: [
					"checkout-index", "--prefix=\(transaction.replacementsURL.path)/", "-z", "--stdin",
				],
				at: root, standardInput: replacements.joined(separator: "\0") + "\0",
				environment: environment, allowsLFSDownloads: true)
		}
		let reference = "refs/heads/\(context.branchName)"
		do {
			try await requestValidateResetContext(context, at: root)
			for path in captures {
				try Task.checkCancellation()
				try transaction.capture(path: path)
				_ = try discardFileFingerprintType(path: path, in: transaction.originalsURL)
			}
			let replacingPaths = Set(replacements)
			var replacedDirectories: Set<String> = []
			for path in captures {
				var ancestors: [String] = []
				var parent = path[...]
				while let slash = parent.lastIndex(of: "/") {
					parent = parent[..<slash]
					ancestors.append(String(parent))
					if replacingPaths.contains(String(parent)) {
						replacedDirectories.formUnion(ancestors)
						break
					}
				}
			}
			for path in replacedDirectories.sorted(by: { $0.utf8.count > $1.utf8.count }) {
				try transaction.removeEmptyDirectory(at: path)
			}
			for path in replacements {
				try transaction.validateReplacementDestination(for: path)
			}
			for path in replacements {
				try Task.checkCancellation()
				try transaction.installReplacement(for: path)
			}
			try await requestValidateResetContext(context, at: root)
			try Task.checkCancellation()
			let update =
				"update \(reference) \(target) \(context.headHash)\nupdate ORIG_HEAD \(context.headHash)\n"
			_ = try await Task {
				try await runner.requestRun(
					arguments: ["update-ref", "-m", "reset: moving to \(target)", "--stdin"],
					at: root, standardInput: update)
			}.value
			do {
				try index.installIndex()
			} catch {
				do {
					_ = try await Task {
						try await runner.requestRun(
							arguments: ["update-ref", reference, context.headHash, target], at: root)
					}.value
				} catch {
					throw GitRepositoryError.commandFailed(
						"Reset failed to install the index and restore \(reference) to \(context.headHash). \(error.localizedDescription)"
					)
				}
				throw error
			}
		} catch {
			throw commands.discardRollbackError(transaction, cause: error)
		}
		try commands.archiveOriginals(in: transaction)
	}

	private func resetIndexEntries(at root: URL, environment: [String: String] = [:]) async throws
		-> [String: String]
	{
		let result = try await runner.requestRun(
			arguments: ["ls-files", "-t", "--stage", "-z"], at: root, environment: environment)
		var entries: [String: String] = [:]
		for record in result.standardOutputData.split(separator: 0) {
			guard let entry = String(data: record, encoding: .utf8), let tab = entry.firstIndex(of: "\t")
			else { throw GitRepositoryError.invalidOutput }
			let path = String(entry[entry.index(after: tab)...])
			guard entries.updateValue(String(entry[..<tab]), forKey: path) == nil else {
				throw GitRepositoryError.invalidOutput
			}
		}
		return entries
	}

	private func requestSparseResetPaths(
		_ paths: Set<String>, at root: URL, environment: [String: String]
	) async throws -> Set<String> {
		guard !paths.isEmpty else { return [] }
		let sparse = try await runner.requestRun(
			arguments: ["config", "--bool", "--get", "core.sparseCheckout"], at: root,
			acceptedTerminationStatuses: [0, 1])
		guard sparse.standardOutput == "true\n" else { return [] }
		let included = try await runner.requestRun(
			arguments: ["sparse-checkout", "check-rules", "-z"], at: root,
			standardInput: paths.sorted().joined(separator: "\0") + "\0"
		).standardOutput.split(separator: "\0").map(String.init)
		let excluded = paths.subtracting(included)
		if !excluded.isEmpty {
			_ = try await runner.requestRun(
				arguments: ["update-index", "--skip-worktree", "-z", "--stdin"], at: root,
				standardInput: excluded.sorted().joined(separator: "\0") + "\0",
				environment: environment)
		}
		return excluded
	}

	private func discardFileFingerprintType(path: String, in directory: URL) throws
		-> FileAttributeType?
	{
		do {
			let file = directory.appending(path: path)
			let type =
				try FileManager.default.attributesOfItem(atPath: file.path)[.type] as? FileAttributeType
			guard type == .typeRegular || type == .typeSymbolicLink else {
				throw GitRepositoryError.commandFailed("A selected path is no longer an individual file.")
			}
			return type
		} catch let error as CocoaError
			where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile
		{
			return nil
		}
	}

	private func requestValidateResetContext(_ context: GitResetContext, at repositoryURL: URL)
		async throws
	{
		guard
			let branch = try await commands.requestBranches(at: repositoryURL).first(where: \.isCurrent),
			branch.name == context.branchName, branch.hash == context.headHash
		else {
			throw GitRepositoryError.commandFailed(
				"The current branch or HEAD has changed. Open Reset again to review the new target.")
		}
	}
}

extension LocalGitOperationsRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitOperationsRepository {
		Self(runner: runner)
	}
}
