import DomainRepositoryContentInterface
import DomainRepositorySyncInterface
import Foundation

public struct RepositorySyncDependencies {
	public let contentUseCase: any RepositoryContentUseCase
	public let referencesUseCase: any RepositorySyncUseCase
	public let repositoryURL: @MainActor () -> URL?
	public let canAutomaticallyFetch: @MainActor () -> Bool
	public let automaticFetchInterval: Duration

	public init(
		contentUseCase: any RepositoryContentUseCase,
		referencesUseCase: any RepositorySyncUseCase,
		repositoryURL: @escaping @MainActor () -> URL?,
		canAutomaticallyFetch: @escaping @MainActor () -> Bool = { true },
		automaticFetchInterval: Duration = .seconds(60)
	) {
		self.contentUseCase = contentUseCase
		self.referencesUseCase = referencesUseCase
		self.repositoryURL = repositoryURL
		self.canAutomaticallyFetch = canAutomaticallyFetch
		self.automaticFetchInterval = automaticFetchInterval
	}
}
