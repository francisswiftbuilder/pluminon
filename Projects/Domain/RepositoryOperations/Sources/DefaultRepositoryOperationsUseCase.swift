import DomainRepositoryOperationsInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryOperationsUseCase: RepositoryOperationsUseCase {
	private let repository: any GitOperationsRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitOperationsRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func rebase(
		onto branchName: String, expecting currentBranch: GitBranch, at repositoryURL: URL
	) async throws
		-> RepositorySnapshot
	{
		try await repository.requestRebase(
			onto: branchName, expecting: currentBranch, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func cherryPick(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestCherryPick(
			commitHash: commitHash,
			mainline: mainline,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func revert(
		commitHash: String,
		mainline: Int?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestRevert(
			commitHash: commitHash,
			mainline: mainline,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func perform(
		_ action: RepositoryOperationAction,
		for operation: RepositoryOperation,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestPerformOperationAction(
			action, for: operation.kind, expecting: operation, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func reset(
		to commitHash: String,
		mode: GitResetMode,
		expecting context: GitResetContext,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestReset(
			to: commitHash, mode: mode, expecting: context, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func mergeBranch(
		named name: String, expecting currentBranch: GitBranch, at repositoryURL: URL
	) async throws
		-> RepositorySnapshot
	{
		try await repository.requestMergeBranch(
			named: name, expecting: currentBranch, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}
}
