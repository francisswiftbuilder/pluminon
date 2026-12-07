import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryConflictsUseCase: Sendable {
	func resolve(
		_ conflict: GitConflict,
		using resolution: GitConflictResolution,
		expecting content: GitConflictContent,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func loadConflictContent(
		for conflict: GitConflict,
		at repositoryURL: URL
	) async throws -> GitConflictContent
	func resolveHunk(
		_ hunk: GitConflictHunk,
		in conflict: GitConflict,
		using resolution: GitConflictHunkResolution,
		expecting expectedContents: String,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func markResolved(
		_ conflict: GitConflict, expecting content: GitConflictContent, at repositoryURL: URL
	)
		async throws -> RepositorySnapshot
}
