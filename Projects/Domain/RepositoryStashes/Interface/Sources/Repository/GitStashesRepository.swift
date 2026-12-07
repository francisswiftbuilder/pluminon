import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public protocol GitStashesRepository: Sendable {
	func requestStashDiff(
		for stash: GitStash,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String
	func requestStashImageDiff(
		for stash: GitStash,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff
	@discardableResult func requestCreateStash(
		message: String,
		includeUntracked: Bool,
		at repositoryURL: URL
	) async throws -> RepositoryStashOutcome
	@discardableResult func requestApplyStash(
		_ stash: GitStash, restoreIndex: Bool, at repositoryURL: URL
	) async throws
		-> RepositoryStashOutcome
	@discardableResult func requestPopStash(
		_ stash: GitStash, restoreIndex: Bool, at repositoryURL: URL
	) async throws
		-> RepositoryStashOutcome
	@discardableResult func requestDropStash(_ stash: GitStash, at repositoryURL: URL) async throws
		-> RepositoryStashOutcome
}

extension GitStashesRepository {
	public func requestStashDiff(for stash: GitStash, at repositoryURL: URL) async throws -> String {
		try await requestStashDiff(for: stash, options: GitDiffOptions(), at: repositoryURL)
	}
}
