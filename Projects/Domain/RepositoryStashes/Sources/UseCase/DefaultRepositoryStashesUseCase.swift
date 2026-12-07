import DomainRepositoryStashesInterface
import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public struct DefaultRepositoryStashesUseCase: RepositoryStashesUseCase {
	private let repository: any GitStashesRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitStashesRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func loadDiff(for stash: GitStash, options: GitDiffOptions, at repositoryURL: URL)
		async throws
		-> String
	{
		try await repository.requestStashDiff(
			for: stash,
			options: options,
			at: repositoryURL
		)
	}

	public func loadImageDiff(
		for stash: GitStash,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		try await repository.requestStashImageDiff(
			for: stash,
			path: path,
			previousPath: previousPath,
			at: repositoryURL
		)
	}

	public func createStash(message: String, includeUntracked: Bool, at repositoryURL: URL)
		async throws
		-> RepositoryStashMutationResult
	{
		try await requestMutation(at: repositoryURL) {
			try await repository.requestCreateStash(
				message: message, includeUntracked: includeUntracked, at: repositoryURL)
		}
	}

	public func applyStash(_ stash: GitStash, restoreIndex: Bool = true, at repositoryURL: URL)
		async throws
		-> RepositoryStashMutationResult
	{
		try await requestMutation(at: repositoryURL) {
			try await repository.requestApplyStash(stash, restoreIndex: restoreIndex, at: repositoryURL)
		}
	}

	public func popStash(_ stash: GitStash, restoreIndex: Bool = true, at repositoryURL: URL)
		async throws
		-> RepositoryStashMutationResult
	{
		try await requestMutation(at: repositoryURL) {
			try await repository.requestPopStash(stash, restoreIndex: restoreIndex, at: repositoryURL)
		}
	}

	public func dropStash(_ stash: GitStash, at repositoryURL: URL) async throws
		-> RepositoryStashMutationResult
	{
		try await requestMutation(at: repositoryURL) {
			try await repository.requestDropStash(stash, at: repositoryURL)
		}
	}

	private func requestMutation(
		at repositoryURL: URL,
		_ operation: @Sendable () async throws -> RepositoryStashOutcome
	) async throws -> RepositoryStashMutationResult {
		let outcome = try await operation()
		try Task.checkCancellation()
		let snapshot = try await loadSnapshot(repositoryURL)
		try Task.checkCancellation()
		return RepositoryStashMutationResult(outcome: outcome, snapshot: snapshot)
	}
}
