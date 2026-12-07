import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public protocol GitDiffRepository: Sendable {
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
	func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange]
	func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange]
}

extension GitDiffRepository {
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

extension GitDiffRepository {
	public func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		let relatedPaths = Set([change.path, change.previousPath].compactMap { $0 })
		return try await requestWorkingTreeChanges(at: repositoryURL).filter { candidate in
			let candidatePaths = Set([candidate.path, candidate.previousPath].compactMap { $0 })
			return !relatedPaths.isDisjoint(with: candidatePaths)
		}
	}
}
