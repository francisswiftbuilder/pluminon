import CoreGitExecutionInterface
import DomainRepositoryCommitInterface

public protocol GitCommitRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitCommitRepository
}
