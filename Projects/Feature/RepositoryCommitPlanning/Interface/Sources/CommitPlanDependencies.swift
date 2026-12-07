import DomainRepositoryCommitPlanningInterface
import DomainRepositoryContentInterface
import Foundation

public struct CommitPlanDependencies {
	public let useCase: any RepositoryCommitPlanningUseCase
	public let contentUseCase: any RepositoryContentUseCase
	public let repositoryURL: @MainActor () -> URL?

	public init(
		useCase: any RepositoryCommitPlanningUseCase,
		contentUseCase: any RepositoryContentUseCase,
		repositoryURL: @escaping @MainActor () -> URL?
	) {
		self.useCase = useCase
		self.contentUseCase = contentUseCase
		self.repositoryURL = repositoryURL
	}
}
