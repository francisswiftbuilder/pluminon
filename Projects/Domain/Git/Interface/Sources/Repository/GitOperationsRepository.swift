import Foundation

public protocol GitOperationsRepository: Sendable {
	func requestRebase(
		onto branchName: String, expecting currentBranch: GitBranch, at repositoryURL: URL) async throws
	func requestCherryPick(commitHash: String, mainline: Int?, at repositoryURL: URL) async throws
	func requestRevert(commitHash: String, mainline: Int?, at repositoryURL: URL) async throws
	func requestResolveConflict(
		_ conflict: GitConflict,
		using resolution: GitConflictResolution,
		expecting content: GitConflictContent,
		at repositoryURL: URL
	) async throws
	func requestConflictContent(
		for conflict: GitConflict,
		at repositoryURL: URL
	) async throws -> GitConflictContent
	func requestResolveConflictHunk(
		_ hunk: GitConflictHunk,
		in conflict: GitConflict,
		using resolution: GitConflictHunkResolution,
		expecting expectedContents: String,
		at repositoryURL: URL
	) async throws
	func requestMarkConflictResolved(
		_ conflict: GitConflict, expecting content: GitConflictContent, at repositoryURL: URL
	) async throws
	func requestPerformOperationAction(
		_ action: RepositoryOperationAction,
		for operation: RepositoryOperationKind,
		at repositoryURL: URL
	) async throws
	func requestReset(
		to commitHash: String, mode: GitResetMode, expecting context: GitResetContext,
		at repositoryURL: URL
	) async throws
}
