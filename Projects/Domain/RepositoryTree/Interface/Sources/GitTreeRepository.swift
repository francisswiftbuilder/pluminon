import Foundation
import SharedRepositoryStateInterface

public protocol GitTreeRepository: Sendable {
	func requestFileTree(at repositoryURL: URL) async throws -> [RepositoryTreeNode]
	func requestFileContents(at path: String, in repositoryURL: URL) async throws -> Data
}
