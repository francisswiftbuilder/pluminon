import Foundation
import SharedRepositoryStateInterface

public protocol GitOperationsRepository: Sendable {
	func requestRebase(
		onto branchName: String, expecting currentBranch: GitBranch, at repositoryURL: URL) async throws
	func requestCherryPick(commitHash: String, mainline: Int?, at repositoryURL: URL) async throws
	func requestRevert(commitHash: String, mainline: Int?, at repositoryURL: URL) async throws
	func requestPerformOperationAction(
		_ action: RepositoryOperationAction,
		for operation: RepositoryOperationKind,
		expecting reviewed: RepositoryOperation?,
		at repositoryURL: URL
	) async throws
	func requestReset(
		to commitHash: String, mode: GitResetMode, expecting context: GitResetContext,
		at repositoryURL: URL
	) async throws
	func requestMergeBranch(
		named name: String, expecting currentBranch: GitBranch, at repositoryURL: URL) async throws
}
