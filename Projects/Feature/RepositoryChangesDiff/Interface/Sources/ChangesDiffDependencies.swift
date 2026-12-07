import CoreRepositoryDiffInterface
import DomainRepositoryDiffInterface
import Foundation

public struct ChangesDiffDependencies {
	public let changesUseCase: any RepositoryDiffUseCase
	public let preferences: WorkspaceDiffPreferences
	public let repositoryURL: @MainActor () -> URL?

	public init(
		changesUseCase: any RepositoryDiffUseCase,
		preferences: WorkspaceDiffPreferences,
		repositoryURL: @escaping @MainActor () -> URL?
	) {
		self.changesUseCase = changesUseCase
		self.preferences = preferences
		self.repositoryURL = repositoryURL
	}
}
