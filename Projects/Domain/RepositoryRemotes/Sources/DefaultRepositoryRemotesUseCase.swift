import DomainRepositoryRemotesInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryRemotesUseCase: RepositoryRemotesUseCase {
	private let repository: any GitRemotesRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitRemotesRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func addRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestAddRemote(
			named: name,
			fetchURL: fetchURL,
			pushURL: pushURL,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func renameRemote(
		named name: String,
		to newName: String,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestRenameRemote(named: name, to: newName, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func updateRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestUpdateRemote(
			named: name,
			fetchURL: fetchURL,
			pushURL: pushURL,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func deleteRemote(named name: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await repository.requestDeleteRemote(named: name, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}
}
