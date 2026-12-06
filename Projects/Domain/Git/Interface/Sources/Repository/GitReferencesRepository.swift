import Foundation

public protocol GitReferencesRepository: GitReferenceReading {
	func requestSwitchBranch(named name: String, at repositoryURL: URL) async throws
	func requestCreateBranch(named name: String, at repositoryURL: URL) async throws
	func requestCreateBranch(
		named name: String, from source: GitBranchCreationSource, checkout: Bool, at repositoryURL: URL
	) async throws
	func requestCreateBranch(
		named name: String,
		from commitHash: String,
		at repositoryURL: URL
	) async throws
	func requestCheckoutCommit(_ commitHash: String, at repositoryURL: URL) async throws
	func requestCreateTrackingBranch(
		named name: String,
		tracking remoteBranch: String,
		at repositoryURL: URL
	) async throws
	func requestDeleteBranch(named name: String, at repositoryURL: URL) async throws
	func requestForceDeleteBranches(_ branches: [GitBranch], at repositoryURL: URL) async throws
		-> GitBranchDeletionOutcome
	func requestRenameBranch(named name: String, to newName: String, at repositoryURL: URL)
		async throws
	func requestMergeBranch(
		named name: String, expecting currentBranch: GitBranch, at repositoryURL: URL) async throws
	func requestCreateTag(
		named name: String,
		message: String,
		commitHash: String,
		at repositoryURL: URL
	) async throws
	func requestDeleteTag(_ tag: GitTag, at repositoryURL: URL) async throws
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
		_ target: GitPushTarget, expecting currentBranch: GitBranch?, at repositoryURL: URL)
		async throws
	func requestForcePush(
		_ target: GitPushTarget, expecting branch: GitBranch, remotes: [GitRemote],
		at repositoryURL: URL
	)
		async throws
	func requestPushTags(remote name: String, at repositoryURL: URL) async throws -> String?
	func requestAddRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws
	func requestRenameRemote(named name: String, to newName: String, at repositoryURL: URL)
		async throws
	func requestUpdateRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws
	func requestDeleteRemote(named name: String, at repositoryURL: URL) async throws
	func requestDeleteRemoteBranch(_ branch: GitRemoteBranch, at repositoryURL: URL) async throws
		-> GitBranchDeletionOutcome
	func requestValidateRemoteBranchDeletion(_ branch: GitRemoteBranch, at repositoryURL: URL)
		async throws
}

extension GitReferencesRepository {
	public func requestFetchAll(at repositoryURL: URL) async throws {
		try await requestFetchAll(at: repositoryURL, allowsUserInteraction: true)
	}
}
