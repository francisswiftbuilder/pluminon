public protocol GitRepository:
	GitRepositoryOpening, GitContentRepository, GitChangesRepository, GitReferencesRepository,
	GitOperationsRepository, GitStashesRepository
{}
