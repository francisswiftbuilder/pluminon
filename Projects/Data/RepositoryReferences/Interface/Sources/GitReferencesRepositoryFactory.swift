import CoreGitExecutionInterface
import DomainRepositoryReferencesInterface
import Foundation

public protocol GitReferencesRepositoryFactory {
	static func makeRepository(
		runner: any GitCommandRunning,
		fetchRemote: @escaping @Sendable (String, URL, Bool) async throws -> Void
	) -> any GitReferencesRepository
}
