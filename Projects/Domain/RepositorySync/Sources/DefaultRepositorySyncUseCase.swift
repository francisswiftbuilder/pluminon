import DomainRepositorySyncInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct DefaultRepositorySyncUseCase: RepositorySyncUseCase {
	private let repository: any GitSyncRepository
	private let loadSnapshot: @Sendable (URL) async throws -> RepositorySnapshot

	public init(
		repository: any GitSyncRepository,
		loadSnapshot: @escaping @Sendable (URL) async throws -> RepositorySnapshot
	) {
		self.repository = repository
		self.loadSnapshot = loadSnapshot
	}

	public func pushAction(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState
	) -> RepositoryPushAction {
		guard let currentBranch, !operationState.isDetached, operationState.isIdle else {
			return .unavailable
		}
		if currentBranch.upstream != nil {
			return .upstream
		}
		let remoteNames = remotes.map(\.name)
		switch remoteNames.count {
		case 0:
			return .unavailable
		case 1:
			return .setUpstream(remoteName: remoteNames[0], branchName: currentBranch.name)
		default:
			return .chooseRemote(remoteNames: remoteNames, branchName: currentBranch.name)
		}
	}

	public func fetch(remote name: String, at repositoryURL: URL) async throws -> RepositorySnapshot {
		try await repository.requestFetch(remote: name, at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func fetchAll(at repositoryURL: URL) async throws -> RepositorySnapshot {
		try await repository.requestFetchAll(at: repositoryURL)
		return try await loadSnapshot(repositoryURL)
	}

	public func fetchAutomatically(at repositoryURL: URL) async throws {
		try await repository.requestFetchAll(at: repositoryURL, allowsUserInteraction: false)
	}

	public func preparePull(expecting branch: GitBranch, at repositoryURL: URL) async throws
		-> RepositoryPullPreparation
	{
		let outcome = try await repository.requestPreparePull(expecting: branch, at: repositoryURL)
		let snapshot = try await loadSnapshot(repositoryURL)
		return RepositoryPullPreparation(outcome: outcome, snapshot: snapshot)
	}

	public func resolvePull(
		_ divergence: RepositoryPullDivergence,
		using resolution: RepositoryPullResolution,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		try await repository.requestResolvePull(
			divergence,
			using: resolution,
			at: repositoryURL
		)
		return try await loadSnapshot(repositoryURL)
	}

	public func push(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		selectedRemoteName: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		let target = try pushTarget(
			currentBranch: currentBranch,
			remotes: remotes,
			operationState: operationState,
			selectedRemoteName: selectedRemoteName
		)
		try await repository.requestPush(
			target, expecting: currentBranch, remotes: remotes, at: repositoryURL)
		return try await loadSnapshotAfterPush(at: repositoryURL)
	}

	public func forcePush(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		selectedRemoteName: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot {
		let target = try pushTarget(
			currentBranch: currentBranch,
			remotes: remotes,
			operationState: operationState,
			selectedRemoteName: selectedRemoteName
		)
		guard let currentBranch else { throw GitRepositoryError.invalidOutput }
		try await repository.requestForcePush(
			target, expecting: currentBranch, remotes: remotes, at: repositoryURL)
		return try await loadSnapshotAfterPush(at: repositoryURL)
	}

	public func pushTags(remote name: String, at repositoryURL: URL) async throws
		-> RepositoryReferenceMutationResult
	{
		let message = try await repository.requestPushTags(remote: name, at: repositoryURL)
		return await resultAfterMutation(
			"Tag push finished.", messages: [message].compactMap { $0 }, at: repositoryURL)
	}

	private func loadSnapshotAfterPush(at repositoryURL: URL) async throws -> RepositorySnapshot {
		do {
			return try await loadSnapshot(repositoryURL)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			throw GitRepositoryError.commandFailed(
				"Push succeeded, but Pluminon couldn’t refresh this repository.\n\n\(error.localizedDescription)"
			)
		}
	}

	private func pushTarget(
		currentBranch: GitBranch?,
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		selectedRemoteName: String?
	) throws -> GitPushTarget {
		if let selectedRemoteName, !remotes.contains(where: { $0.name == selectedRemoteName }) {
			throw GitRepositoryError.commandFailed("The selected remote no longer exists.")
		}
		switch pushAction(
			currentBranch: currentBranch,
			remotes: remotes,
			operationState: operationState
		) {
		case .unavailable:
			throw GitRepositoryError.commandFailed("Choose a branch and a remote before pushing.")
		case .upstream:
			return .upstream(branchName: currentBranch?.name, remoteName: selectedRemoteName)
		case .setUpstream(let remoteName, let branchName):
			return .setUpstream(remoteName: remoteName, branchName: branchName)
		case .chooseRemote(let remoteNames, let branchName):
			guard let selectedRemoteName, remoteNames.contains(selectedRemoteName) else {
				throw GitRepositoryError.commandFailed("Choose a remote to push to.")
			}
			return .setUpstream(
				remoteName: selectedRemoteName,
				branchName: branchName
			)
		}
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
