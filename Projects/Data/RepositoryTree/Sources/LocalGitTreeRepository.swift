import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryTreeInterface
import DomainRepositoryTreeInterface
import Foundation
import SharedRepositoryStateInterface

public struct LocalGitTreeRepository: GitTreeRepository, GitTreeRepositoryFactory {
	private actor TreeCache {
		private var lastPaths: Set<String> = []
		private var nodes: [RepositoryTreeNode] = []

		func tree(for paths: Set<String>) -> [RepositoryTreeNode] {
			if paths != lastPaths {
				nodes = GitOutputParser.buildFileTree(paths: Array(paths))
				lastPaths = paths
			}
			return nodes
		}
	}

	private let treeCache = TreeCache()
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestFileTree(at repositoryURL: URL) async throws -> [RepositoryTreeNode] {
		async let listed = runner.requestRun(
			arguments: ["ls-files", "-t", "--cached", "--others", "--exclude-standard", "-z"],
			at: repositoryURL)
		async let removed = runner.requestRun(
			arguments: ["ls-files", "--deleted", "-z"], at: repositoryURL)
		let (files, missing) = try await (listed, removed)
		let deleted = Set(try missing.validatedOutput().split(separator: "\0"))
		var paths = Set<String>()
		for entry in try files.validatedOutput().split(separator: "\0") {
			guard !entry.hasPrefix("S ") else { continue }
			let path = entry.dropFirst(2)
			if !deleted.contains(path) { paths.insert(String(path)) }
		}
		return await treeCache.tree(for: paths)
	}

	public func requestFileContents(at path: String, in repositoryURL: URL) async throws -> Data {
		try await commands.requestFileContents(at: path, in: repositoryURL)
	}
}

extension LocalGitTreeRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitTreeRepository {
		Self(runner: runner)
	}
}
