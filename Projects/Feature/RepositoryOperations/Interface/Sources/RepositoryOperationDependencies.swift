import DomainRepositoryContentInterface
import DomainRepositoryOperationsInterface
import Foundation

public struct RepositoryOperationDependencies {
	public let contentUseCase: any RepositoryContentUseCase
	public let referencesUseCase: any RepositoryMerging
	public let operationsUseCase: (any RepositoryOperationsUseCase)?
	public let repositoryURL: @MainActor () -> URL?

	public init(
		contentUseCase: any RepositoryContentUseCase,
		referencesUseCase: any RepositoryMerging,
		operationsUseCase: (any RepositoryOperationsUseCase)?,
		repositoryURL: @escaping @MainActor () -> URL?
	) {
		self.contentUseCase = contentUseCase
		self.referencesUseCase = referencesUseCase
		self.operationsUseCase = operationsUseCase
		self.repositoryURL = repositoryURL
	}
}
