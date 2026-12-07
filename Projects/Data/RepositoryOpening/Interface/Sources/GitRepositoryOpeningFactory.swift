import CoreGitExecutionInterface
import DomainRepositoryOpeningInterface

public protocol GitRepositoryOpeningFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitRepositoryOpening
}
