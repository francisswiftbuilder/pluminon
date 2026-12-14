import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryContentInterface
import DomainRepositoryContentInterface
import Foundation
import SharedRepositoryStateInterface

public struct LocalGitContentRepository: GitContentRepository, GitContentRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestAmendChanges(at repositoryURL: URL) async throws -> [GitAmendChange] {
		guard let base = try await commands.requestAmendBase(at: repositoryURL) else { return [] }
		let result = try await runner.requestRun(
			arguments: [
				"diff",
				"--cached",
				"--name-status",
				"--find-renames",
				"-z",
				base,
				"--",
			],
			at: repositoryURL
		)
		return GitOutputParser.parseAmendChanges(result.standardOutput)
	}

	public func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange] {
		try await commands.requestWorkingTreeChanges(at: repositoryURL)
	}

	public func requestBranches(at repositoryURL: URL) async throws -> [GitBranch] {
		try await commands.requestBranches(at: repositoryURL)
	}

	public func requestReviewedState(at repositoryURL: URL) async throws
		-> (state: RepositoryOperationState, review: RepositorySnapshot.CommitReview?)
	{
		let (state, review) = try await commands.worktree.requestReviewedState(at: repositoryURL)
		return (state, review)
	}

	public func requestOperationState(at repositoryURL: URL) async throws -> RepositoryOperationState
	{
		try await commands.requestOperationState(at: repositoryURL)
	}

	public func requestRemotes(at repositoryURL: URL) async throws -> [GitRemote] {
		try await commands.requestRemotes(at: repositoryURL)
	}

	public func requestTags(at repositoryURL: URL) async throws -> [GitTag] {
		try await commands.requestTags(at: repositoryURL)
	}

	public func requestStashes(at repositoryURL: URL) async throws -> [GitStash] {
		try await commands.requestStashes(at: repositoryURL)
	}
}

extension LocalGitContentRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitContentRepository {
		Self(runner: runner)
	}
}
