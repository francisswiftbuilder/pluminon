import DomainGitHubInterface

public protocol GitHubClientFactory {
	static func makeClient() -> any GitHubRepositoryAccess
}
