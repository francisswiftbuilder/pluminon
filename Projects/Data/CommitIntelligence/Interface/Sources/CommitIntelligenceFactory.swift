import DomainRepositoryCommitPlanningInterface

public protocol CommitIntelligenceFactory {
	static func makeGenerator() -> any CommitPlanGenerating
}
