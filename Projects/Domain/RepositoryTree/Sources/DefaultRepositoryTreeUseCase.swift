import DomainRepositoryTreeInterface
import Foundation

public struct DefaultRepositoryTreeUseCase: RepositoryTreeUseCase {
	private let repository: any GitTreeRepository

	public init(repository: any GitTreeRepository) {
		self.repository = repository
	}

	public func loadFileContents(at path: String, in repositoryURL: URL) async throws -> Data {
		try await repository.requestFileContents(at: path, in: repositoryURL)
	}
}
