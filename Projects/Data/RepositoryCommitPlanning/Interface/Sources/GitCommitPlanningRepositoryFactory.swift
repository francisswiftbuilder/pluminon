import CoreGitExecutionInterface
import DomainRepositoryCommitPlanningInterface

public protocol GitCommitPlanningRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitCommitPlanningRepository
}
