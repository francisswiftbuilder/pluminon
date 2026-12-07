import CoreGitExecutionInterface
import DomainRepositoryTreeInterface

public protocol GitTreeRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitTreeRepository
}
