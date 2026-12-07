import CoreGitExecutionInterface
import DomainRepositoryOperationsInterface

public protocol GitOperationsRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitOperationsRepository
}
