import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

extension GitRepositoryCommands {
	public func requestIndexURL(at repositoryURL: URL) async throws -> URL {
		let path = try await runner.requestRun(
			arguments: ["rev-parse", "--path-format=absolute", "--git-path", "index"], at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		return URL(fileURLWithPath: path)
	}

	public func makeDiscardTransaction(at root: URL) async throws -> GitDiscardTransaction {
		let directory = try await worktree.requestWorktreeGitDirectory(at: root)
		return try GitDiscardTransaction(repositoryURL: root, gitDirectory: directory)
	}

	public func discardRollbackError(_ transaction: GitDiscardTransaction, cause: any Error)
		-> any Error
	{
		if transaction.rollback() { return cause }
		return GitRepositoryError.commandFailed(
			"The operation was interrupted. The original files are in \(transaction.originalsURL.path).\n\n\(cause.localizedDescription)"
		)
	}

	public func archiveOriginals(in transaction: GitDiscardTransaction) throws {
		do {
			try transaction.archiveOriginals(using: archiveDiscardedFiles)
		} catch {
			throw GitRepositoryError.commandFailed(
				"The operation finished. The original files are in \(transaction.originalsURL.path).\n\n\(error.localizedDescription)"
			)
		}
	}

	public func requestValidateCurrentBranch(_ expected: GitBranch, at repositoryURL: URL)
		async throws
	{
		guard
			try await worktree.requestHeadBranchReference(at: repositoryURL)
				== "refs/heads/\(expected.name)",
			try await worktree.requestHeadHash(at: repositoryURL) == expected.hash
		else {
			throw GitRepositoryError.commandFailed(
				"The current branch or HEAD changed. Review the branch and try again.")
		}
	}

	public func requestMerge(reference: String, at repositoryURL: URL) async throws {
		try await requestEnsureIdle(at: repositoryURL)
		let target = try await requestCommitObject(reference, at: repositoryURL)
		try await untrackedFileProtection.checkMerge(intoHeadFrom: target, at: repositoryURL)
		let branchPrefix = "refs/heads/"
		let message =
			reference.hasPrefix(branchPrefix)
			? ["-m", "Merge branch '\(reference.dropFirst(branchPrefix.count))'"] : []
		do {
			_ = try await runner.requestRun(
				arguments: ["merge", "--no-edit", "--no-overwrite-ignore"] + message + ["--", target],
				at: repositoryURL, allowsLFSDownloads: true
			)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			let operationState = try? await requestOperationState(at: repositoryURL)
			guard operationState?.operation?.kind == .merge, operationState?.hasConflicts == true else {
				throw error
			}
		}
	}

	public func requestRebase(reference: String, at repositoryURL: URL) async throws {
		try await requestEnsureIdle(at: repositoryURL)
		let upstream = try await requestCommitObject(reference, at: repositoryURL)
		let ancestor = try await runner.requestRun(
			arguments: ["merge-base", "--is-ancestor", upstream, "HEAD"], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		if ancestor.terminationStatus == 0 {
			let merges = try await runner.requestRun(
				arguments: ["rev-list", "--max-count=1", "--merges", "\(upstream)..HEAD", "--"],
				at: repositoryURL)
			if merges.standardOutput.isEmpty { return }
		}
		let head = try await requestCommitObject("HEAD", at: repositoryURL)
		let branch = try await worktree.requestHeadBranchReference(at: repositoryURL)
		// Run the normal hook before taking the filesystem inventory. Hooks may generate local files.
		_ = try await runner.requestRun(
			arguments: ["hook", "run", "--ignore-missing", "pre-rebase", "--", upstream],
			at: repositoryURL,
			environment: operationEnvironment, allowsLFSDownloads: true)
		guard try await worktree.requestHeadHash(at: repositoryURL) == head,
			try await worktree.requestHeadBranchReference(at: repositoryURL) == branch
		else {
			throw GitRepositoryError.commandFailed(
				"HEAD changed during the pre-rebase hook. Review the branch and try again.")
		}
		try await untrackedFileProtection.checkRebase(
			onto: upstream, replaying: head, at: repositoryURL)
		try await requestOperationStart(
			arguments: ["rebase", "--no-verify", upstream], expectedOperation: .rebase, at: repositoryURL)
	}

	public func requestCommitObject(_ reference: String, at repositoryURL: URL) async throws
		-> String
	{
		try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--end-of-options", "\(reference)^{commit}"],
			at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
	}

	public var operationEnvironment: [String: String] {
		[
			"GIT_EDITOR": "true",
			"GIT_SEQUENCE_EDITOR": "true",
			"GIT_MERGE_AUTOEDIT": "no",
		]
	}

	public func requestOperationStart(
		arguments: [String],
		expectedOperation: RepositoryOperationKind,
		at repositoryURL: URL
	) async throws {
		do {
			_ = try await runner.requestRun(
				arguments: arguments,
				at: repositoryURL,
				environment: operationEnvironment,
				allowsLFSDownloads: true
			)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			let state = try? await requestOperationState(at: repositoryURL)
			guard state?.operation?.kind == expectedOperation, state?.hasConflicts == true else {
				throw error
			}
		}
	}

	public func requestValidateReference(_ name: String, prefix: String, at repositoryURL: URL)
		async throws
	{
		guard !name.isEmpty, !name.hasPrefix("-") else {
			throw GitRepositoryError.commandFailed("Enter a valid Git reference name.")
		}
		let reference = prefix + name
		let result = try await runner.requestRun(
			arguments: ["check-ref-format", "--normalize", reference], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		guard result.standardOutput.trimmingCharacters(in: .newlines) == reference else {
			throw GitRepositoryError.commandFailed("Enter a valid Git reference name.")
		}
	}

	public func requestValidateAvailableReference(
		_ name: String, prefix: String, at repositoryURL: URL
	)
		async throws
	{
		try await requestValidateReference(name, prefix: prefix, at: repositoryURL)
		let reference = prefix + name
		let refs = try await runner.requestRun(
			arguments: ["for-each-ref", "--format=%(refname)", prefix], at: repositoryURL)
		for existing in refs.standardOutput.split(whereSeparator: \.isNewline) {
			if existing == reference {
				throw GitRepositoryError.commandFailed("“\(name)” already exists. Choose another name.")
			}
			if existing.hasPrefix(reference + "/") || reference.hasPrefix(existing + "/") {
				throw GitRepositoryError.commandFailed(
					"“\(name)” conflicts with “\(existing.dropFirst(prefix.count))”. Choose another name.")
			}
		}
	}

	public func requestMutation<Value: Sendable>(
		at repositoryURL: URL, _ operation: @Sendable () async throws -> Value
	) async throws -> Value {
		try await runner.withSelectedAccount {
			let url = try await requestCommonGitDirectory(at: repositoryURL)
			return try await GitRepositoryMutationCoordinator.shared.withMutation(
				at: url, operation: operation)
		}
	}

	public func requestCommonGitDirectory(at repositoryURL: URL) async throws -> URL {
		let directory = try await runner.requestRun(
			arguments: ["rev-parse", "--path-format=absolute", "--git-common-dir"], at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		return URL(fileURLWithPath: directory).standardizedFileURL.resolvingSymlinksInPath()
	}

	public func requestEnsureIdle(at repositoryURL: URL) async throws {
		let state = try await requestOperationState(at: repositoryURL)
		guard state.isIdle else {
			throw GitRepositoryError.commandFailed(
				"Finish or abort the current Git operation before starting another action."
			)
		}
	}
}
