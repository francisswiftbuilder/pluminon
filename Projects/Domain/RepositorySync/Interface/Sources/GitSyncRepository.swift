import Foundation
import SharedRepositoryStateInterface

public protocol GitSyncRepository: Sendable {
	func requestFetch(remote name: String, at repositoryURL: URL) async throws
	func requestFetchAll(at repositoryURL: URL, allowsUserInteraction: Bool) async throws
	func requestPreparePull(expecting branch: GitBranch, at repositoryURL: URL) async throws
		-> RepositoryPullOutcome
	func requestResolvePull(
		_ divergence: RepositoryPullDivergence,
		using resolution: RepositoryPullResolution,
		at repositoryURL: URL
	) async throws
	func requestPush(
		_ target: GitPushTarget, expecting currentBranch: GitBranch?, remotes: [GitRemote]?,
		at repositoryURL: URL)
		async throws
	func requestForcePush(
		_ target: GitPushTarget, expecting branch: GitBranch, remotes: [GitRemote],
		at repositoryURL: URL
	)
		async throws
	func requestPushTags(remote name: String, at repositoryURL: URL) async throws -> String?
}

extension GitSyncRepository {
	public func requestFetchAll(at repositoryURL: URL) async throws {
		try await requestFetchAll(at: repositoryURL, allowsUserInteraction: true)
	}
}
