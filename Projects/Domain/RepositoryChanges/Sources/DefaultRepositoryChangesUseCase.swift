import DomainRepositoryChangesInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryChangesUseCase: RepositoryChangesUseCase {
	private let repository: any GitChangesRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitChangesRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func stage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		for change in changes where change.hasWorkingTreeChange {
			try await repository.requestStage(path: change.path, at: repositoryURL)
		}
		return try await loadSnapshot(repositoryURL)
	}

	public func unstage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		for change in changes where change.isStaged {
			try await repository.requestUnstage(change: change, at: repositoryURL)
		}
		return try await loadSnapshot(repositoryURL)
	}

	public func unstageFromAmend(_ changes: [GitAmendChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		for change in changes {
			try await repository.requestUnstageFromAmend(change: change, at: repositoryURL)
		}
		return try await loadSnapshot(repositoryURL)
	}

	public func prepareDiscard(
		for changes: [WorkingTreeChange], at repositoryURL: URL
	) async throws -> GitDiscardContext {
		try await repository.requestDiscardContext(for: changes, at: repositoryURL)
	}

	public func discard(_ context: GitDiscardContext, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await repository.requestDiscard(context, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}
}
