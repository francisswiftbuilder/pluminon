import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryCommitUseCase: Sendable {
	func commit(subject: String, body: String, amending branch: GitBranch?, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
	func amendWithoutEditingMessage(expecting branch: GitBranch, at repositoryURL: URL) async throws
		-> RepositorySnapshot
}
