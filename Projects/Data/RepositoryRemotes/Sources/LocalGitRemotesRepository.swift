import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryRemotesInterface
import DomainRepositoryRemotesInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitRemotesRepository: GitRemotesRepository, GitRemotesRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestAddRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/remotes/", at: repositoryURL)
			try validateRemoteURLs(fetchURL: fetchURL, pushURL: pushURL)
			try await commands.requestModifyConfiguration(at: repositoryURL) { configurationURL in
				let remotes = try await commands.requestRemoteConfiguration(at: repositoryURL)
				guard !remotes.contains(where: { $0.name == name }) else {
					throw GitRepositoryError.commandFailed("A remote with this name already exists.")
				}
				try await commands.requestSetConfigurationValue(
					fetchURL, for: "remote.\(name).url", in: configurationURL, at: repositoryURL)
				try await commands.requestSetConfigurationValue(
					"+refs/heads/*:refs/remotes/\(name)/*", for: "remote.\(name).fetch",
					in: configurationURL, at: repositoryURL)
				try await commands.requestSetConfigurationValue(
					pushURL, for: "remote.\(name).pushurl", in: configurationURL, at: repositoryURL)
			}
		}
	}

	public func requestRenameRemote(
		named name: String,
		to newName: String,
		expecting reviewed: GitRemote? = nil, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await validate(
				reviewed, named: name, in: commands.requestRemoteConfiguration(at: repositoryURL))
			try await commands.requestValidateReference(name, prefix: "refs/remotes/", at: repositoryURL)
			try await commands.requestValidateReference(
				newName, prefix: "refs/remotes/", at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: ["remote", "rename", "--", name, newName], at: repositoryURL)
		}
	}

	public func requestUpdateRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		expecting reviewed: GitRemote? = nil, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/remotes/", at: repositoryURL)
			try validateRemoteURLs(fetchURL: fetchURL, pushURL: pushURL)
			try await commands.requestModifyConfiguration(at: repositoryURL) { configurationURL in
				let configured = try await commands.requestRemoteConfiguration(at: repositoryURL)
				try validate(reviewed, named: name, in: configured)
				let local = try await commands.requestConfiguredRemotes(
					from: configurationURL, at: repositoryURL)
				guard let remote = configured.first(where: { $0.name == name }) else {
					throw GitRepositoryError.commandFailed(
						"The remote no longer exists. Refresh and try again.")
				}
				guard !remote.hasMultipleURLs else {
					throw GitRepositoryError.commandFailed(
						"This remote has multiple URLs. Edit its URLs with Git to preserve all destinations.")
				}
				guard let localRemote = local.first(where: { $0.name == name }),
					localRemote.fetchURLs == remote.fetchURLs, localRemote.pushURLs == remote.pushURLs
				else {
					throw GitRepositoryError.commandFailed(
						"The remote URLs are defined outside the repository’s main configuration. Edit them in their original configuration file."
					)
				}
				try await commands.requestSetConfigurationValue(
					fetchURL, for: "remote.\(name).url", in: configurationURL, at: repositoryURL)
				try await commands.requestSetConfigurationValue(
					pushURL, for: "remote.\(name).pushurl", in: configurationURL, at: repositoryURL)
			}
		}
	}

	private func validate(_ reviewed: GitRemote?, named name: String, in remotes: [GitRemote]) throws
	{
		guard let reviewed else { return }
		guard reviewed.name == name, let current = remotes.first(where: { $0.name == name }),
			current.fetchURLs == reviewed.fetchURLs, current.pushURLs == reviewed.pushURLs
		else {
			throw GitRepositoryError.commandFailed("The remote changed. Review its URLs and try again.")
		}
	}

	private func validateRemoteURLs(fetchURL: String, pushURL: String?) throws {
		for url in [fetchURL, pushURL].compactMap({ $0 })
		where url.isEmpty || url.hasPrefix("-")
			|| url.rangeOfCharacter(from: .controlCharacters) != nil
			|| GitRemoteURLValidator.containsEmbeddedCredential(url)
		{
			throw GitRepositoryError.invalidRemoteURL
		}
	}

	public func requestDeleteRemote(
		named name: String, expecting reviewed: GitRemote? = nil, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await validate(
				reviewed, named: name, in: commands.requestRemoteConfiguration(at: repositoryURL))
			try await commands.requestValidateReference(name, prefix: "refs/remotes/", at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: ["remote", "remove", "--", name], at: repositoryURL)
		}
	}
}

extension LocalGitRemotesRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitRemotesRepository {
		Self(runner: runner)
	}
}
