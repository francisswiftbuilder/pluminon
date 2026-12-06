import DomainGitInterface
import Foundation

public struct DefaultRepositoryContentUseCase: RepositoryContentUseCase {
	private let repository: any GitContentRepository

	public init(repository: any GitContentRepository) {
		self.repository = repository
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
		async let fileTree = repository.requestFileTree(at: repositoryURL)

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
				try await repository.requestCommitHistory(at: repositoryURL, includingTags: true), nil
			)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			try Task.checkCancellation()
			let warning = error.localizedDescription
			let history = try? await repository.requestCommitHistory(
				at: repositoryURL, includingTags: false)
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

	public func loadFileContents(at path: String, in repositoryURL: URL) async throws -> Data {
		try await repository.requestFileContents(at: path, in: repositoryURL)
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
			? try await repository.requestFileTree(at: repositoryURL) : snapshot.fileTree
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
