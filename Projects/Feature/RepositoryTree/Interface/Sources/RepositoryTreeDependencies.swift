import DomainRepositoryTreeInterface
import Foundation

public struct RepositoryTreeDependencies {
	public let contentUseCase: any RepositoryTreeUseCase

	public init(contentUseCase: any RepositoryTreeUseCase) {
		self.contentUseCase = contentUseCase
	}
}
