import CoreGitExecutionInterface
import DomainRepositoryHistoryInterface

public protocol GitHistoryRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitHistoryRepository
}
