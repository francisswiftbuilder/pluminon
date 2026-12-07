import CoreGitExecutionInterface
import DomainRepositorySyncInterface

public protocol GitSyncRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitSyncRepository
}
