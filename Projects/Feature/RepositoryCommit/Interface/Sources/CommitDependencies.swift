import DomainRepositoryCommitInterface
import DomainRepositoryContentInterface
import Foundation

public struct CommitDependencies {
	public let contentUseCase: any RepositoryContentUseCase
	public let changesUseCase: any RepositoryCommitUseCase
	public let repositoryURL: @MainActor () -> URL?
	public let planningActions: CommitPlanningActions?

	public init(
		contentUseCase: any RepositoryContentUseCase,
		changesUseCase: any RepositoryCommitUseCase,
		repositoryURL: @escaping @MainActor () -> URL?,
		planningActions: CommitPlanningActions? = nil
	) {
		self.contentUseCase = contentUseCase
		self.changesUseCase = changesUseCase
		self.repositoryURL = repositoryURL
		self.planningActions = planningActions
	}
}
