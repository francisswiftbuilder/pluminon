import CoreGitCredentialInterface
import FeatureGitAccount
import FeatureGitHubBrowserInterface
import SharedGitHubInterface

@MainActor
final class RepositoryGitHubBrowserState: GitHubBrowserState {
	private let model: GitAccountViewModel

	init(model: GitAccountViewModel) {
		self.model = model
	}

	var account: GitCredentialDescriptor? { model.account }
	var repositoryAccessRevision: Int { model.repositoryAccessRevision }
	var repositoryDetailsRevision: Int { model.repositoryDetailsRevision }
	var accessibleRepositories: [GitHubRepository]? { model.accessibleRepositories }
	var repositoryLoadError: String? { model.repositoryLoadError }
	var isLoadingRepositories: Bool { model.isLoadingRepositories }

	func loadRepositories(for account: GitCredentialDescriptor, forceRefresh: Bool) async throws
		-> [GitHubRepository]
	{
		try await model.loadRepositories(for: account, forceRefresh: forceRefresh)
	}

	func cachedRepositoryFiles(for repository: GitHubRepository) -> [GitHubRepositoryFile]? {
		model.cachedRepositoryFiles(for: repository)
	}

	func cachedRepositoryReadme(for repository: GitHubRepository) -> PreparedRepositoryReadme? {
		model.cachedRepositoryReadme(for: repository)
	}

	func loadRepositoryFiles(
		for repository: GitHubRepository, account: GitCredentialDescriptor
	) async throws {
		try await model.loadRepositoryFiles(for: repository, account: account)
	}

	func loadRepositoryReadme(
		for repository: GitHubRepository, account: GitCredentialDescriptor
	) async throws {
		try await model.loadRepositoryReadme(for: repository, account: account)
	}
}
