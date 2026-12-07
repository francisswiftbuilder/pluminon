import CoreGitExecutionInterface
import DomainRepositoryChangesInterface

public protocol GitChangesRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitChangesRepository
}
