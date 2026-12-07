import Foundation
import SharedRepositoryStateInterface

public protocol GitConflictsRepository: Sendable {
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
}
