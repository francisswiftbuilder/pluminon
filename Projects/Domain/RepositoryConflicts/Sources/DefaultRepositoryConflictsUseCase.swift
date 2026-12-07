import DomainRepositoryConflictsInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryConflictsUseCase: RepositoryConflictsUseCase {
	private let repository: any GitConflictsRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitConflictsRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func resolve(
		_ conflict: GitConflict,
		using resolution: GitConflictResolution,
		expecting expectedContent: GitConflictContent,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestResolveConflict(
			conflict, using: resolution, expecting: expectedContent, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func loadConflictContent(
		for conflict: GitConflict,
		at repositoryURL: URL
	) async throws -> GitConflictContent {
		try await repository.requestConflictContent(for: conflict, at: repositoryURL)
	}

	public func resolveHunk(
		_ hunk: GitConflictHunk,
		in conflict: GitConflict,
		using resolution: GitConflictHunkResolution,
		expecting expectedContents: String,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestResolveConflictHunk(
			hunk,
			in: conflict,
			using: resolution,
			expecting: expectedContents,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func markResolved(
		_ conflict: GitConflict, expecting content: GitConflictContent, at repositoryURL: URL
	)
		async throws -> RepositorySnapshot
	{
		try await repository.requestMarkConflictResolved(
			conflict, expecting: content, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}
}
