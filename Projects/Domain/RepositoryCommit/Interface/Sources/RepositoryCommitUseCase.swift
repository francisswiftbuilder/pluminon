import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryCommitUseCase: Sendable {
	func commit(
		subject: String, body: String, amending branch: GitBranch?,
		review: RepositorySnapshot.CommitReview?, at repositoryURL: URL
	)
		async throws
		-> RepositoryReferenceMutationResult
	func amendWithoutEditingMessage(
		expecting branch: GitBranch, review: RepositorySnapshot.CommitReview?, at repositoryURL: URL
	) async throws
		-> RepositoryReferenceMutationResult
}
