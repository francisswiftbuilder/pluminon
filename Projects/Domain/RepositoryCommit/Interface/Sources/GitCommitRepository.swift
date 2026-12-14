import Foundation
import SharedRepositoryStateInterface

public protocol GitCommitRepository: Sendable {
	func requestCommit(
		subject: String, body: String, amending branch: GitBranch?,
		review: RepositorySnapshot.CommitReview?, at repositoryURL: URL)
		async throws
	func requestAmendWithoutEditingMessage(
		expecting branch: GitBranch, review: RepositorySnapshot.CommitReview?, at repositoryURL: URL)
		async throws
}
