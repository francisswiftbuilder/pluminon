import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryOperationsUseCase: RepositoryMerging {
	func rebase(onto branchName: String, expecting currentBranch: GitBranch, at repositoryURL: URL)
		async throws -> RepositorySnapshot
	func cherryPick(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func revert(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func perform(
		_ action: RepositoryOperationAction,
		for operation: RepositoryOperationKind,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func reset(
		to commitHash: String,
		mode: GitResetMode,
		expecting context: GitResetContext,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
}
