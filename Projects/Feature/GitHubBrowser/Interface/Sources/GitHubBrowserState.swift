import CoreGitCredentialInterface
import SharedGitHubInterface

@MainActor
public protocol GitHubBrowserState: AnyObject {
	var account: GitCredentialDescriptor? { get }
	var repositoryAccessRevision: Int { get }
	var repositoryDetailsRevision: Int { get }
	var accessibleRepositories: [GitHubRepository]? { get }
	var repositoryLoadError: String? { get }
	var isLoadingRepositories: Bool { get }

	func loadRepositories(for account: GitCredentialDescriptor, forceRefresh: Bool) async throws
		-> [GitHubRepository]
	func cachedRepositoryFiles(for repository: GitHubRepository) -> [GitHubRepositoryFile]?
	func cachedRepositoryReadme(for repository: GitHubRepository) -> PreparedRepositoryReadme?
	func loadRepositoryFiles(for repository: GitHubRepository, account: GitCredentialDescriptor)
		async throws
	func loadRepositoryReadme(for repository: GitHubRepository, account: GitCredentialDescriptor)
		async throws
}
