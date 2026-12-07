import CoreGitExecutionInterface
import DomainRepositoryContentInterface

public protocol GitContentRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitContentRepository
}
