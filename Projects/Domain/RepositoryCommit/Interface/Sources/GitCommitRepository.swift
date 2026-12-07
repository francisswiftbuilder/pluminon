import Foundation
import SharedRepositoryStateInterface

public protocol GitCommitRepository: Sendable {
	func requestCommit(
		subject: String, body: String, amending branch: GitBranch?, at repositoryURL: URL)
		async throws
	func requestAmendWithoutEditingMessage(expecting branch: GitBranch, at repositoryURL: URL)
		async throws
}
