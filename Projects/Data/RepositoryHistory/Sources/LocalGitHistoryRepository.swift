import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryHistoryInterface
import DomainRepositoryHistoryInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitHistoryRepository: GitHistoryRepository, GitHistoryRepositoryFactory {
	private struct HistoryKey: Equatable, Sendable {
		let repositoryURL: URL
		let head: String?
		let includingTags: Bool
		let references: Data
		let shallowBoundary: Data?
	}

	private actor HistoryCache {
		private var key: HistoryKey?
		private var commits: [GitCommit] = []

		func history(for key: HistoryKey) -> [GitCommit]? {
			self.key == key ? commits : nil
		}

		func store(_ commits: [GitCommit], for key: HistoryKey) {
			self.key = key
			self.commits = commits
		}
	}

	private let cache = HistoryCache()
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	private func historyKey(at repositoryURL: URL, includingTags: Bool) async throws -> HistoryKey {
		async let head = worktree.requestHeadHash(at: repositoryURL)
		async let refs = runner.requestRun(
			arguments: [
				"for-each-ref", "--format=%(HEAD) %(refname) %(objectname) %(symref)",
				"refs/heads", "refs/remotes", "refs/tags", "refs/replace", "refs/stash",
			],
			at: repositoryURL)
		let directory = try await commands.requestCommonGitDirectory(at: repositoryURL)
		let shallow = directory.appending(path: "shallow")
		let boundary =
			FileManager.default.fileExists(atPath: shallow.path) ? try Data(contentsOf: shallow) : nil
		return try await HistoryKey(
			repositoryURL: repositoryURL, head: head, includingTags: includingTags,
			references: refs.standardOutputData, shallowBoundary: boundary)
	}

	public func requestCommitHistory(at repositoryURL: URL, includingTags: Bool = true) async throws
		-> [GitCommit]
	{
		let format =
			"%H%x1f%h%x1f%P%x1f%an%x1f%ae%x1f%aI%x1f%cn%x1f%ce%x1f%cI%x1f%D%x1f%s%x1f%b%x1e"
		let key = try await historyKey(at: repositoryURL, includingTags: includingTags)
		if let commits = await cache.history(for: key) { return commits }
		let head = key.head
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
			let commits = GitOutputParser.parseCommits(result.standardOutput)
			if try await historyKey(at: repositoryURL, includingTags: includingTags) == key {
				await cache.store(commits, for: key)
			}
			return commits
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
