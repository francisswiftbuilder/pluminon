import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryReferencesUseCase: Sendable {
	func switchBranch(named name: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func createBranch(
		named name: String, from source: GitBranchCreationSource, checkout: Bool, at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult
	func checkoutCommit(_ commitHash: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func deleteBranch(named name: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func deleteBranches(
		localBranches: [GitBranch], remoteBranch: GitRemoteBranch?, at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult
	func renameBranch(named name: String, to newName: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func createTag(
		named name: String,
		message: String,
		commitHash: String,
		at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult
	func deleteTag(_ tag: GitTag, at repositoryURL: URL) async throws
		-> RepositoryReferenceMutationResult
}
