import CoreGitExecutionInterface
import DomainRepositoryRemotesInterface

public protocol GitRemotesRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitRemotesRepository
}
