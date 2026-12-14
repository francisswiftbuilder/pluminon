import Foundation
import SharedRepositoryStateInterface

public protocol GitContentRepository: Sendable {
	func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange]
	func requestBranches(at repositoryURL: URL) async throws -> [GitBranch]
	func requestRemotes(at repositoryURL: URL) async throws -> [GitRemote]
	func requestTags(at repositoryURL: URL) async throws -> [GitTag]
	func requestAmendChanges(at repositoryURL: URL) async throws -> [GitAmendChange]
	func requestReviewedState(at repositoryURL: URL) async throws
		-> (state: RepositoryOperationState, review: RepositorySnapshot.CommitReview?)
	func requestOperationState(at repositoryURL: URL) async throws -> RepositoryOperationState
	func requestStashes(at repositoryURL: URL) async throws -> [GitStash]
}
