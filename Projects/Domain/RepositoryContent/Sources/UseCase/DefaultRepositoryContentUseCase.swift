import DomainRepositoryContentInterface
import Foundation
import SharedRepositoryStateInterface

public struct DefaultRepositoryContentUseCase: RepositoryContentUseCase {
	private let repository: any GitContentRepository

	private let readHistory: @Sendable (URL, Bool) async throws -> [GitCommit]
	private let readTree: @Sendable (URL) async throws -> [RepositoryTreeNode]

	public init(
		repository: any GitContentRepository,
		readHistory: @escaping @Sendable (URL, Bool) async throws -> [GitCommit],
		readTree: @escaping @Sendable (URL) async throws -> [RepositoryTreeNode]
	) {
		self.repository = repository
		self.readHistory = readHistory
		self.readTree = readTree
	}

	public func loadSnapshot(at repositoryURL: URL) async throws -> RepositorySnapshot {
		async let changes = repository.requestWorkingTreeChanges(at: repositoryURL)
		async let amendChanges = repository.requestAmendChanges(at: repositoryURL)
		async let history = loadHistory(at: repositoryURL)
		async let branches = repository.requestBranches(at: repositoryURL)
		async let remotes = repository.requestRemotes(at: repositoryURL)
		async let operationState = repository.requestOperationState(at: repositoryURL)
		async let tags = loadTags(at: repositoryURL)
		async let stashes = repository.requestStashes(at: repositoryURL)
		async let fileTree = readTree(repositoryURL)

		let (historyResult, tagResult) = try await (history, tags)
		return try await RepositorySnapshot(
			changes: changes,
			amendChanges: amendChanges,
			commits: historyResult.commits,
			branches: branches,
			remotes: remotes,
			operationState: operationState,
			tags: tagResult.tags,
			stashes: stashes,
			fileTree: fileTree,
			historyWarning: historyResult.warning,
			tagsWarning: tagResult.warning
		)
	}

	private func loadHistory(at repositoryURL: URL) async throws -> (
		commits: [GitCommit], warning: String?
	) {
		do {
			return (
				try await readHistory(repositoryURL, true), nil
			)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			try Task.checkCancellation()
			let warning = error.localizedDescription
			let history = try? await readHistory(repositoryURL, false)
			try Task.checkCancellation()
			return (history ?? [], warning)
		}
	}

	private func loadTags(at repositoryURL: URL) async throws -> (tags: [GitTag], warning: String?) {
		do {
			return (try await repository.requestTags(at: repositoryURL), nil)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			try Task.checkCancellation()
			return ([], error.localizedDescription)
		}
	}

	public func refreshWorkingTree(in snapshot: RepositorySnapshot, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
	{
		async let changes = repository.requestWorkingTreeChanges(at: repositoryURL)
		async let amendChanges = repository.requestAmendChanges(at: repositoryURL)
		async let operationState = repository.requestOperationState(at: repositoryURL)
		let fileTree =
			snapshot.commits.isEmpty
			? try await readTree(repositoryURL) : snapshot.fileTree
		return try await RepositorySnapshot(
			changes: changes,
			amendChanges: amendChanges,
			commits: snapshot.commits,
			branches: snapshot.branches,
			remotes: snapshot.remotes,
			operationState: operationState,
			tags: snapshot.tags,
			stashes: snapshot.stashes,
			fileTree: fileTree,
			historyWarning: snapshot.historyWarning,
			tagsWarning: snapshot.tagsWarning)
	}
}
