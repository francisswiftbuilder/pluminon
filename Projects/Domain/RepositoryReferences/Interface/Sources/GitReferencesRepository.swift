import Foundation
import SharedRepositoryStateInterface

public protocol GitReferencesRepository: Sendable {
	func requestBranches(at repositoryURL: URL) async throws -> [GitBranch]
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
	func requestCreateTag(
		named name: String,
		message: String,
		commitHash: String,
		at repositoryURL: URL
	) async throws
	func requestDeleteTag(_ tag: GitTag, at repositoryURL: URL) async throws
	func requestDeleteRemoteBranch(_ branch: GitRemoteBranch, at repositoryURL: URL) async throws
		-> GitBranchDeletionOutcome
	func requestValidateRemoteBranchDeletion(_ branch: GitRemoteBranch, at repositoryURL: URL)
		async throws
}
