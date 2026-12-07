import CoreGitExecutionInterface
import DomainRepositoryStashesInterface

public protocol GitStashesRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitStashesRepository
}
