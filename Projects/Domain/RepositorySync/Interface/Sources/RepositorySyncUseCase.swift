import Foundation
import SharedRepositoryStateInterface

public protocol RepositorySyncUseCase: Sendable {
	func pushAction(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState
	) -> RepositoryPushAction
	func fetch(remote name: String, at repositoryURL: URL) async throws -> RepositorySnapshot
	func fetchAll(at repositoryURL: URL) async throws -> RepositorySnapshot
	func fetchAutomatically(at repositoryURL: URL) async throws
	func preparePull(expecting branch: GitBranch, at repositoryURL: URL) async throws
		-> RepositoryPullPreparation
	func resolvePull(
		_ divergence: RepositoryPullDivergence,
		using resolution: RepositoryPullResolution,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func push(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		selectedRemoteName: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func forcePush(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		selectedRemoteName: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func pushTags(remote name: String, at repositoryURL: URL) async throws
		-> RepositoryReferenceMutationResult
}
