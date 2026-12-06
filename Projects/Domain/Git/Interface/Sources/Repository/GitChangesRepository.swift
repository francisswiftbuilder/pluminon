import Foundation

public protocol GitChangesRepository: GitWorkingTreeReading {
	func requestCommitDiff(
		for commit: GitCommit,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String
	func requestDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String
	func requestAmendDiff(
		for change: GitAmendChange,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String
	func requestImageDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		at repositoryURL: URL
	) async throws -> GitImageDiff
	func requestAmendImageDiff(
		for change: GitAmendChange,
		at repositoryURL: URL
	) async throws -> GitImageDiff
	func requestCommitImageDiff(
		for commit: GitCommit,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff
	func requestStage(path: String, at repositoryURL: URL) async throws
	func requestUnstage(change: WorkingTreeChange, at repositoryURL: URL) async throws
	func requestApplyDiffLine(
		_ selection: GitDiffLineSelection,
		action: GitDiffLineAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws
	func requestApplyDiffHunk(
		_ selection: GitDiffHunkSelection,
		action: GitDiffHunkAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws
	func requestDiscardContext(for changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> GitDiscardContext
	func requestDiscard(_ context: GitDiscardContext, at repositoryURL: URL) async throws
	func requestUnstageFromAmend(change: GitAmendChange, at repositoryURL: URL) async throws
	func requestCommit(
		subject: String, body: String, amending branch: GitBranch?, at repositoryURL: URL)
		async throws
	func requestAmendWithoutEditingMessage(expecting branch: GitBranch, at repositoryURL: URL)
		async throws
}

extension GitChangesRepository {
	public func requestCommitDiff(for commit: GitCommit, at repositoryURL: URL) async throws
		-> String
	{
		try await requestCommitDiff(for: commit, options: GitDiffOptions(), at: repositoryURL)
	}

	public func requestDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		at repositoryURL: URL
	) async throws -> String {
		try await requestDiff(
			for: change,
			source: source,
			options: GitDiffOptions(),
			at: repositoryURL
		)
	}

	public func requestAmendDiff(for change: GitAmendChange, at repositoryURL: URL) async throws
		-> String
	{
		try await requestAmendDiff(for: change, options: GitDiffOptions(), at: repositoryURL)
	}
}
