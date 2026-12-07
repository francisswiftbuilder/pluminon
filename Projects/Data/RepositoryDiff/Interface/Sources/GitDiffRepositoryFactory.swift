import CoreGitExecutionInterface
import DomainRepositoryDiffInterface

public protocol GitDiffRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitDiffRepository
}
