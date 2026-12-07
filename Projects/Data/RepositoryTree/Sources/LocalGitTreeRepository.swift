import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryTreeInterface
import DomainRepositoryTreeInterface
import Foundation
import SharedRepositoryStateInterface

public struct LocalGitTreeRepository: GitTreeRepository, GitTreeRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestFileTree(at repositoryURL: URL) async throws -> [RepositoryTreeNode] {
		let paths: [String]
		do {
			let result = try await runner.requestRun(
				arguments: ["ls-tree", "-r", "-z", "--name-only", "HEAD"],
				at: repositoryURL
			)
			paths = result.standardOutput.split(separator: "\0").map(String.init)
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			let result = try await runner.requestRun(
				arguments: ["ls-files", "--cached", "--others", "--exclude-standard", "-z"],
				at: repositoryURL
			)
			paths = result.standardOutput.split(separator: "\0").map(String.init)
		}
		return GitOutputParser.buildFileTree(paths: paths)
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
