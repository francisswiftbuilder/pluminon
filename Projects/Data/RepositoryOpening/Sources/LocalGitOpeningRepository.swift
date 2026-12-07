import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryOpeningInterface
import DomainRepositoryOpeningInterface
import Foundation
import SharedGitErrorInterface

public struct LocalGitOpeningRepository: GitRepositoryOpening, GitRepositoryOpeningFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestRepositoryRoot(at url: URL) async throws -> URL {
		try await commands.requestRepositoryRoot(at: url)
	}

	public func requestCloneRepository(
		from remoteURL: String,
		into directoryURL: URL
	) async throws -> URL {
		let remoteURL = remoteURL.trimmingCharacters(in: .whitespacesAndNewlines)
		guard let repositoryName = repositoryName(from: remoteURL),
			GitRemoteURLValidator.containsEmbeddedCredential(remoteURL) == false
		else {
			throw GitRepositoryError.invalidRemoteURL
		}
		let resolvedRemote = try await runner.requestRun(
			arguments: ["ls-remote", "--get-url", "--", remoteURL], at: directoryURL
		).standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !GitRemoteURLValidator.containsEmbeddedCredential(resolvedRemote) else {
			throw GitRepositoryError.invalidRemoteURL
		}

		let repositoryURL =
			directoryURL
			.appending(path: repositoryName, directoryHint: .isDirectory)
			.standardizedFileURL
		guard FileManager.default.fileExists(atPath: repositoryURL.path) == false else {
			throw GitRepositoryError.repositoryAlreadyExists
		}
		let stagingURL = directoryURL.appending(
			path: ".pluminon-clone-\(UUID().uuidString)", directoryHint: .isDirectory)
		try FileManager.default.createDirectory(at: stagingURL, withIntermediateDirectories: false)
		defer { try? FileManager.default.removeItem(at: stagingURL) }
		_ = try await runner.requestRun(
			arguments: ["clone", "--", remoteURL, stagingURL.path],
			at: directoryURL,
			isNetworkOperation: true,
			requiresSSHTrustScope: GitRemoteURLValidator.isSSHRemote(resolvedRemote)
		)
		try Task.checkCancellation()
		do {
			try FileManager.default.moveItem(at: stagingURL, to: repositoryURL)
		} catch let error as CocoaError where error.code == .fileWriteFileExists {
			throw GitRepositoryError.repositoryAlreadyExists
		}
		return repositoryURL
	}

	private func repositoryName(from remoteURL: String) -> String? {
		guard remoteURL.isEmpty == false else { return nil }
		let trimmedURL = remoteURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
		guard
			let component = trimmedURL.split(whereSeparator: { $0 == "/" || $0 == ":" }).last
		else { return nil }

		var name = String(component)
		if name.hasSuffix(".git") {
			name.removeLast(4)
		}
		guard name.isEmpty == false, name != ".", name != ".." else { return nil }
		return name
	}
}

extension LocalGitOpeningRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitRepositoryOpening {
		Self(runner: runner)
	}
}
