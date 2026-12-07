import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryHistoryInterface
import DomainRepositoryHistoryInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitHistoryRepository: GitHistoryRepository, GitHistoryRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestCommitHistory(at repositoryURL: URL, includingTags: Bool = true) async throws
		-> [GitCommit]
	{
		let format =
			"%H%x1f%h%x1f%P%x1f%an%x1f%ae%x1f%aI%x1f%cn%x1f%ce%x1f%cI%x1f%D%x1f%s%x1f%b%x1e"
		let head = try await worktree.requestHeadHash(at: repositoryURL)
		let refs = ["--branches", "--remotes"] + (includingTags ? ["--tags"] : [])
		do {
			let result = try await runner.requestRun(
				arguments: [
					"log",
					"--no-show-signature",
					"--no-notes",
				] + refs + [
					"--topo-order",
					"--pretty=format:\(format)",
				] + [head].compactMap { $0 } + ["--"],
				at: repositoryURL
			)
			return GitOutputParser.parseCommits(result.standardOutput)
		} catch let error as GitRepositoryError {
			if error.errorDescription?.contains("does not have any commits yet") == true {
				return []
			}
			throw error
		}
	}
}

extension LocalGitHistoryRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitHistoryRepository {
		Self(runner: runner)
	}
}
