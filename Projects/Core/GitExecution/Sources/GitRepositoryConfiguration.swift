import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

extension GitRepositoryCommands {
	public func pinnedEndpoint(_ url: String, tracking: [String] = [])
		-> (name: String, environment: [String: String])
	{
		let name = "pluminon-push-\(UUID().uuidString)"
		let address = "\(name)-endpoint"
		var settings = tracking.map { ("remote.\(name).fetch", $0) }
		settings += [("remote.\(name).url", address), ("url.\(url).insteadOf", address)]
		return (name, gitConfigurationEnvironment(settings))
	}

	public func gitConfigurationEnvironment(_ settings: [(key: String, value: String)]) -> [String:
		String]
	{
		guard !settings.isEmpty else { return [:] }
		var environment = ["GIT_CONFIG_COUNT": String(settings.count)]
		for (index, setting) in settings.enumerated() {
			environment["GIT_CONFIG_KEY_\(index)"] = setting.key
			environment["GIT_CONFIG_VALUE_\(index)"] = setting.value
		}
		return environment
	}

	public func requestRemoteURLs(named name: String, usesPushURL: Bool, at repositoryURL: URL)
		async throws -> [String]
	{
		var arguments = ["remote", "get-url"]
		if usesPushURL {
			arguments.append("--push")
		}
		arguments.append(contentsOf: ["--all", name])
		let result = try await runner.requestRun(
			arguments: arguments,
			at: repositoryURL,
			acceptedTerminationStatuses: [0, 2]
		)
		return result.standardOutput.split(whereSeparator: \.isNewline).map(String.init)
	}

	public func requestSetConfigurationValue(
		_ value: String?, for key: String, in configurationURL: URL, at repositoryURL: URL
	) async throws {
		if let value {
			_ = try await runner.requestRun(
				arguments: ["config", "--file", configurationURL.path, "--replace-all", "--", key, value],
				at: repositoryURL
			)
		} else {
			_ = try await runner.requestRun(
				arguments: ["config", "--file", configurationURL.path, "--unset-all", "--", key],
				at: repositoryURL,
				acceptedTerminationStatuses: [0, 5]
			)
		}
	}

	public func requestConfiguredRemotes(
		from configurationURL: URL, at repositoryURL: URL
	) async throws -> [GitRemote] {
		let result = try await runner.requestRun(
			arguments: [
				"config", "--file", configurationURL.path, "--no-includes",
				"--null", "--get-regexp", "^remote\\.",
			],
			at: repositoryURL, acceptedTerminationStatuses: [0, 1])
		return GitOutputParser.parseRemotes(result.standardOutput)
	}

	public func requestRemoteConfiguration(at repositoryURL: URL) async throws -> [GitRemote] {
		GitOutputParser.parseRemotes(try await requestRemoteConfigurationOutput(at: repositoryURL))
	}

	public func requestRemoteConfigurationOutput(at repositoryURL: URL) async throws -> String {
		try await runner.requestRun(
			arguments: ["config", "--null", "--get-regexp", "^remote\\."], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1]
		).standardOutput
	}

	public func requestModifyConfiguration(
		at repositoryURL: URL, _ operation: @Sendable (URL) async throws -> Void
	) async throws {
		let transaction = try await requestConfigurationTransaction(at: repositoryURL)
		try await operation(transaction.stagingURL)
		try transaction.commit()
	}

	public func requestConfigurationTransaction(at repositoryURL: URL) async throws
		-> GitConfigurationTransaction
	{
		let result = try await runner.requestRun(
			arguments: ["rev-parse", "--path-format=absolute", "--git-path", "config"], at: repositoryURL)
		let url = URL(fileURLWithPath: result.standardOutput.trimmingCharacters(in: .newlines))
		do {
			return try GitConfigurationTransaction(configurationURL: url)
		} catch let error as POSIXError where error.code == .EEXIST {
			throw GitRepositoryError.commandFailed(
				"Another Git process is updating this repository’s configuration. Wait for it to finish and retry."
			)
		}
	}
}
