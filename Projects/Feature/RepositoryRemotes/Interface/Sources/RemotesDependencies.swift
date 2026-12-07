import DomainRepositoryContentInterface
import DomainRepositoryReferencesInterface
import DomainRepositoryRemotesInterface
import Foundation

public struct RemotesDependencies {
	public let contentUseCase: any RepositoryContentUseCase
	public let referencesUseCase: any RepositoryRemotesUseCase
	public let branchDeletionUseCase: any RepositoryReferencesUseCase
	public let repositoryURL: @MainActor () -> URL?

	public init(
		contentUseCase: any RepositoryContentUseCase,
		referencesUseCase: any RepositoryRemotesUseCase,
		branchDeletionUseCase: any RepositoryReferencesUseCase,
		repositoryURL: @escaping @MainActor () -> URL?
	) {
		self.contentUseCase = contentUseCase
		self.referencesUseCase = referencesUseCase
		self.branchDeletionUseCase = branchDeletionUseCase
		self.repositoryURL = repositoryURL
	}
}
