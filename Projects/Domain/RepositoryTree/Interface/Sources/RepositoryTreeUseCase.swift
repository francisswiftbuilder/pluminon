import Foundation

public protocol RepositoryTreeUseCase: Sendable {
	func loadFileContents(at path: String, in repositoryURL: URL) async throws -> Data
}
