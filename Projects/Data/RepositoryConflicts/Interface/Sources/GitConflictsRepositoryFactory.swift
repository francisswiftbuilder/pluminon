import CoreGitExecutionInterface
import DomainRepositoryConflictsInterface

public protocol GitConflictsRepositoryFactory {
	static func makeRepository(runner: any GitCommandRunning) -> any GitConflictsRepository
}
