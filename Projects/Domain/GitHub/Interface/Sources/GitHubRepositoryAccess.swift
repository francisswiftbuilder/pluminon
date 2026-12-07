import SharedGitHubInterface

public protocol GitHubRepositoryAccess: Sendable {
	func account(token: String) async throws -> GitHubAccount
	func repositories(
		token: String, progress: @Sendable ([GitHubRepository]) async -> Void
	) async throws -> [GitHubRepository]
	func repositoryFiles(for repository: GitHubRepository, token: String) async throws
		-> [GitHubRepositoryFile]
	func repositoryReadme(for repository: GitHubRepository, token: String) async throws
		-> GitHubRepositoryReadme
}

extension GitHubRepositoryAccess {
	public func repositories(token: String) async throws -> [GitHubRepository] {
		try await repositories(token: token, progress: { _ in })
	}
}
