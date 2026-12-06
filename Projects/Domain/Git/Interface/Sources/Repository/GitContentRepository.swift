import Foundation

public protocol GitContentRepository: GitWorkingTreeReading, GitReferenceReading {
	func requestAmendChanges(at repositoryURL: URL) async throws -> [GitAmendChange]
	func requestCommitHistory(at repositoryURL: URL, includingTags: Bool) async throws -> [GitCommit]
	func requestOperationState(at repositoryURL: URL) async throws -> RepositoryOperationState
	func requestStashes(at repositoryURL: URL) async throws -> [GitStash]
	func requestFileTree(at repositoryURL: URL) async throws -> [RepositoryTreeNode]
	func requestFileContents(at path: String, in repositoryURL: URL) async throws -> Data
}
