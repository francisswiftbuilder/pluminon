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
		subject: String, body: String, amending branch: GitBranch?,
		review: RepositorySnapshot.CommitReview? = nil, at repositoryURL: URL
	) async throws
		-> RepositoryReferenceMutationResult
	{
		try await repository.requestCommit(
			subject: subject,
			body: body,
			amending: branch,
			review: review,
			at: repositoryURL
		)
		return await resultAfterCommit(at: repositoryURL)
	}

	public func amendWithoutEditingMessage(
		expecting branch: GitBranch, review: RepositorySnapshot.CommitReview? = nil,
		at repositoryURL: URL
	)
		async throws
		-> RepositoryReferenceMutationResult
	{
		try await repository.requestAmendWithoutEditingMessage(
			expecting: branch, review: review, at: repositoryURL)
		return await resultAfterCommit(at: repositoryURL)
	}

	private func resultAfterCommit(at repositoryURL: URL) async -> RepositoryReferenceMutationResult {
		do {
			return RepositoryReferenceMutationResult(snapshot: try await loadSnapshot(repositoryURL))
		} catch {
			return RepositoryReferenceMutationResult(
				snapshot: nil,
				message:
					"Commit succeeded, but the repository could not be refreshed. \(error.localizedDescription)"
			)
		}
	}
}
