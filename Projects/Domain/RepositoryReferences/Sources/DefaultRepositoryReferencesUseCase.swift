import DomainRepositoryReferencesInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct DefaultRepositoryReferencesUseCase: RepositoryReferencesUseCase {
	private let repository: any GitReferencesRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitReferencesRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func switchBranch(named name: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await repository.requestSwitchBranch(named: name, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func createBranch(
		named name: String, from source: GitBranchCreationSource, checkout: Bool, at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult {
		try await repository.requestCreateBranch(
			named: name, from: source, checkout: checkout, at: repositoryURL)
		return await resultAfterMutation("Branch created.", at: repositoryURL)
	}

	public func checkoutCommit(_ commitHash: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await repository.requestCheckoutCommit(commitHash, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func deleteBranch(named name: String, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await repository.requestDeleteBranch(named: name, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func deleteBranches(
		localBranches: [GitBranch], remoteBranch: GitRemoteBranch?, at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult {
		var messages: [String] = []
		if let remoteBranch, !localBranches.isEmpty {
			try await repository.requestValidateRemoteBranchDeletion(remoteBranch, at: repositoryURL)
			let current = try await repository.requestBranches(at: repositoryURL)
			guard
				localBranches.allSatisfy({ branch in
					!current.contains { $0.name == branch.name }
						|| current.contains {
							$0.name == branch.name && $0.hash == branch.hash && $0.tracks(remoteBranch)
						}
				})
			else {
				throw GitRepositoryError.commandFailed(
					"The tracking branches changed. Review the deletion again.")
			}
		}
		if !localBranches.isEmpty {
			let outcome = try await repository.requestForceDeleteBranches(
				localBranches, at: repositoryURL)
			if case .deletedWithWarning(let message) = outcome { messages.append(message) }
		}
		if let remoteBranch {
			do {
				let outcome = try await repository.requestDeleteRemoteBranch(
					remoteBranch, at: repositoryURL)
				if case .deletedWithWarning(let message) = outcome { messages.append(message) }
			} catch {
				try Task.checkCancellation()
				guard !localBranches.isEmpty else { throw error }
				let names = localBranches.map { "“\($0.name)”" }.joined(separator: ", ")
				messages.append(
					"Deleted local branches \(names). The remote branch “\(remoteBranch.remoteDisplayName)” could not be deleted. \(error.localizedDescription)"
				)
			}
		}
		return await resultAfterMutation(
			"Branch deletion finished.", messages: messages, at: repositoryURL)
	}

	public func renameBranch(
		named name: String,
		to newName: String,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestRenameBranch(named: name, to: newName, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func createTag(
		named name: String,
		message: String,
		commitHash: String,
		at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult {
		try await repository.requestCreateTag(
			named: name,
			message: message,
			commitHash: commitHash,
			at: repositoryURL
		)
		return await resultAfterMutation("Tag created.", at: repositoryURL)
	}

	public func deleteTag(_ tag: GitTag, at repositoryURL: URL) async throws
		-> RepositoryReferenceMutationResult
	{
		try await repository.requestDeleteTag(tag, at: repositoryURL)
		return await resultAfterMutation("Tag deleted.", at: repositoryURL)
	}

	private func resultAfterMutation(
		_ completion: String, messages: [String] = [], at repositoryURL: URL
	)
		async -> RepositoryReferenceMutationResult
	{
		do {
			return RepositoryReferenceMutationResult(
				snapshot: try await loadSnapshot(repositoryURL),
				message: messages.isEmpty ? nil : messages.joined(separator: "\n\n"))
		} catch {
			let refresh =
				"\(completion) Pluminon couldn’t refresh the repository. \(error.localizedDescription)"
			return RepositoryReferenceMutationResult(
				snapshot: nil, message: (messages + [refresh]).joined(separator: "\n\n"))
		}
	}
}
