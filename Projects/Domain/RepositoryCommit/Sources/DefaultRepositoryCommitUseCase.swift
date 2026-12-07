import DomainRepositoryCommitInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryCommitUseCase: RepositoryCommitUseCase {
	private let repository: any GitCommitRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitCommitRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func commit(
		subject: String, body: String, amending branch: GitBranch?, at repositoryURL: URL
	) async throws
		-> RepositorySnapshot
	{
		try await repository.requestCommit(
			subject: subject,
			body: body,
			amending: branch,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func amendWithoutEditingMessage(expecting branch: GitBranch, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
	{
		try await repository.requestAmendWithoutEditingMessage(expecting: branch, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}
}
