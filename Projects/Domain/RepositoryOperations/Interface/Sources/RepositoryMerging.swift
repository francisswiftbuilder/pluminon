import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryMerging: Sendable {
	func mergeBranch(named name: String, expecting currentBranch: GitBranch, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
}
