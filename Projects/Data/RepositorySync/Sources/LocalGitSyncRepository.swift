import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositorySyncInterface
import DomainRepositorySyncInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitSyncRepository: GitSyncRepository, GitSyncRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestFetch(remote name: String, at repositoryURL: URL) async throws {
		try await requestFetch(remote: name, reference: nil, at: repositoryURL)
	}

	private func requestFetch(
		remote name: String, reference: String?, at repositoryURL: URL,
		allowsUserInteraction: Bool = true
	) async throws {
		let directory = try await commands.requestCommonGitDirectory(at: repositoryURL)
		let urls = try await commands.requestRemoteURLs(
			named: name, usesPushURL: false, at: repositoryURL)
		do {
			guard !urls.contains(where: GitRemoteURLValidator.containsEmbeddedCredential) else {
				throw GitRepositoryError.invalidRemoteURL
			}
			let scope =
				reference == nil ? try await requestScopedPruneRefspecs(for: name, at: repositoryURL) : []
			let arguments =
				scope.isEmpty
				? ["fetch", "--", name] + [reference].compactMap { $0 }
				: ["fetch", "--prune", "--no-prune-tags", "--refmap=", "--", name] + scope
			_ = try await runner.requestRun(
				arguments: arguments, at: repositoryURL, isNetworkOperation: true,
				requiresSSHTrustScope: urls.contains(where: GitRemoteURLValidator.isSSHRemote),
				allowsUserInteraction: allowsUserInteraction)
			if reference == nil {
				await GitRemoteFetchState.shared.record(
					in: directory, remote: name, url: urls.first, error: nil)
			}
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			if reference == nil {
				await GitRemoteFetchState.shared.record(
					in: directory, remote: name, url: urls.first, error: error.localizedDescription)
			}
			throw error
		}
	}

	public func requestFetchAll(at repositoryURL: URL, allowsUserInteraction: Bool) async throws {
		let remoteNames = try await requestRemoteNames(at: repositoryURL)
		let configuration = try await runner.requestRun(
			arguments: [
				"config", "-z", "--type=bool", "--get-regexp",
				"^remote\\..*\\.(skipfetchall|skipdefaultupdate)$",
			],
			at: repositoryURL, acceptedTerminationStatuses: [0, 1])
		var skip: [String: Bool] = [:]
		for record in configuration.standardOutput.split(separator: "\0") {
			let fields = record.split(separator: "\n", maxSplits: 1)
			if fields.count == 2, let dot = fields[0].lastIndex(of: ".") {
				skip[String(fields[0].dropFirst("remote.".count)[..<dot])] = fields[1] == "true"
			}
		}
		var failures: [String] = []
		for name in remoteNames where skip[name] != true {
			do {
				try await requestFetch(
					remote: name, reference: nil, at: repositoryURL,
					allowsUserInteraction: allowsUserInteraction)
			} catch is CancellationError {
				throw CancellationError()
			} catch {
				failures.append("\(name) — \(error.localizedDescription)")
			}
		}
		if !failures.isEmpty {
			throw GitRepositoryError.commandFailed(failures.joined(separator: "\n\n"))
		}
	}

	private func requestScopedPruneRefspecs(for name: String, at repositoryURL: URL) async throws
		-> [String]
	{
		let configuration = try await commands.requestRemoteConfigurationOutput(at: repositoryURL)
		let refspecs = GitFetchRefspec.parseConfiguration(configuration)
		let pruningConfiguration = try await runner.requestRun(
			arguments: [
				"config", "-z", "--type=bool", "--get-regexp", "^(fetch|remote\\..*)\\.(prune|prunetags)$",
			], at: repositoryURL, acceptedTerminationStatuses: [0, 1]
		).standardOutput.split(separator: "\0")
		var pruning: [String: Substring] = [:]
		for record in pruningConfiguration {
			let fields = record.split(separator: "\n", maxSplits: 1)
			if fields.count == 2 { pruning[String(fields[0])] = fields[1] }
		}
		do {
			let prefix = "refs/remotes/\(name)/"
			let destinations = refspecs[name, default: []].compactMap(\.destination)
			guard !destinations.isEmpty, destinations.allSatisfy({ $0.hasPrefix(prefix) }),
				pruning["remote.\(name).prune"] == nil, pruning["fetch.prune"] == nil,
				(pruning["remote.\(name).prunetags"] ?? pruning["fetch.prunetags"]) != "true"
			else { return [] }
			let overlaps = refspecs.contains { remote, mappings in
				remote != name
					&& mappings.compactMap(\.destination).contains { destination in
						guard let wildcard = destination.firstIndex(of: "*") else {
							return destination.hasPrefix(prefix) || prefix.hasPrefix(destination + "/")
						}
						let otherPrefix = destination[..<wildcard]
						return otherPrefix.hasPrefix(prefix) || prefix.hasPrefix(otherPrefix)
					}
			}
			return overlaps ? [] : refspecs[name, default: []].map(\.value)
		}
	}

	public func requestPreparePull(expecting branch: GitBranch, at repositoryURL: URL) async throws
		-> RepositoryPullOutcome
	{
		return try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			guard
				let currentBranch = try await commands.requestBranches(at: repositoryURL).first(
					where: \.isCurrent),
				currentBranch.name == branch.name, currentBranch.hash == branch.hash,
				currentBranch.upstream == branch.upstream
			else {
				throw GitRepositoryError.commandFailed(
					"The current branch, HEAD or upstream has changed. Review the branch before pulling.")
			}
			guard
				let upstream = currentBranch.upstream,
				let remoteName = try await requestConfigurationValue(
					"branch.\(currentBranch.name).remote", at: repositoryURL),
				let mergeReference = try await requestConfigurationValue(
					"branch.\(currentBranch.name).merge", at: repositoryURL)
			else {
				throw GitRepositoryError.commandFailed(
					"현재 브랜치에 upstream이 없습니다. 먼저 upstream을 설정해 주세요."
				)
			}

			try await requestFetch(remote: remoteName, reference: mergeReference, at: repositoryURL)
			guard
				let updatedBranch = try await commands.requestBranches(at: repositoryURL).first(
					where: \.isCurrent),
				updatedBranch.name == currentBranch.name, updatedBranch.hash == currentBranch.hash,
				updatedBranch.upstream == upstream
			else {
				throw GitRepositoryError.commandFailed(
					"The current branch or upstream has changed. Pull again to review its history.")
			}
			let upstreamHash: String
			do {
				upstreamHash = try await runner.requestRun(
					arguments: ["rev-parse", "--verify", "--end-of-options", "@{upstream}^{commit}"],
					at: repositoryURL
				).standardOutput.trimmingCharacters(in: .newlines)
			} catch is CancellationError {
				throw CancellationError()
			} catch {
				throw GitRepositoryError.commandFailed(
					"The upstream branch \(upstream) is unavailable. Check the remote branch and tracking configuration before pulling."
				)
			}

			switch (updatedBranch.aheadCount, updatedBranch.behindCount) {
			case (0, 0):
				return .upToDate
			case (let aheadCount, 0):
				return .aheadOnly(aheadCount: aheadCount)
			case (0, _):
				_ = try await runner.requestRun(
					arguments: ["merge", "--ff-only", "--no-overwrite-ignore", "--", upstreamHash],
					at: repositoryURL, allowsLFSDownloads: true
				)
				return .fastForwarded
			case (let aheadCount, let behindCount):
				return .diverged(
					RepositoryPullDivergence(
						branchName: updatedBranch.name,
						headHash: updatedBranch.hash,
						upstream: upstream,
						upstreamHash: upstreamHash,
						aheadCount: aheadCount,
						behindCount: behindCount
					)
				)
			}
		}
	}

	public func requestResolvePull(
		_ divergence: RepositoryPullDivergence,
		using resolution: RepositoryPullResolution,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			guard try await commands.requestWorkingTreeChanges(at: repositoryURL).isEmpty else {
				throw GitRepositoryError.commandFailed(
					"변경 사항을 먼저 commit하거나 stash한 뒤 pull을 계속해 주세요."
				)
			}
			guard
				let currentBranch = try await commands.requestBranches(at: repositoryURL).first(
					where: \.isCurrent),
				currentBranch.name == divergence.branchName,
				currentBranch.hash == divergence.headHash,
				currentBranch.upstream == divergence.upstream,
				try await runner.requestRun(
					arguments: ["rev-parse", "--verify", "--end-of-options", "@{upstream}^{commit}"],
					at: repositoryURL
				).standardOutput.trimmingCharacters(in: .newlines) == divergence.upstreamHash
			else {
				throw GitRepositoryError.commandFailed(
					"The current branch, HEAD or upstream has changed. Pull again to review its history.")
			}
			switch resolution {
			case .rebase:
				try await commands.requestRebase(reference: divergence.upstreamHash, at: repositoryURL)
			case .merge:
				try await commands.requestMerge(reference: divergence.upstreamHash, at: repositoryURL)
			}
		}
	}

	public func requestPush(
		_ target: GitPushTarget, expecting currentBranch: GitBranch? = nil, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			if let currentBranch {
				try await commands.requestValidateCurrentBranch(currentBranch, at: repositoryURL)
			}
			let command = try await requestPushCommand(for: target, at: repositoryURL)
			let requiresSSHTrustScope = try await requestRemoteUsesSSH(
				named: command.remoteName, usesPushURL: true, at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: command.arguments,
				at: repositoryURL,
				isNetworkOperation: true,
				requiresSSHTrustScope: requiresSSHTrustScope
			)
		}
	}

	public func requestForcePush(
		_ target: GitPushTarget, expecting branch: GitBranch, remotes: [GitRemote],
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			guard
				let current = try await commands.requestBranches(at: repositoryURL).first(
					where: \.isCurrent),
				current.name == branch.name, current.hash == branch.hash,
				current.upstream == branch.upstream,
				current.upstreamRemoteName == branch.upstreamRemoteName,
				current.upstreamRemoteReference == branch.upstreamRemoteReference
			else {
				throw GitRepositoryError.commandFailed(
					"The current branch, HEAD or upstream has changed. Review the branch before force pushing."
				)
			}
			let command = try await requestPushCommand(for: target, at: repositoryURL)
			guard command.sourceReference == "refs/heads/\(branch.name)" else {
				throw GitRepositoryError.commandFailed("The current branch changed. Review it again.")
			}
			if case .upstream = target {
				let reviewedDestination =
					command.remoteName == branch.upstreamRemoteName
					? branch.upstreamRemoteReference : "refs/heads/\(branch.name)"
				guard command.destinationReference == reviewedDestination else {
					throw GitRepositoryError.commandFailed(
						"The upstream changed. Review the destination again.")
				}
			}
			if case .upstream(_, nil) = target, branch.pushRemoteName != command.remoteName {
				throw GitRepositoryError.commandFailed(
					"The push remote changed. Review the destination again.")
			}
			guard let remote = remotes.first(where: { $0.name == command.remoteName }) else {
				throw GitRepositoryError.commandFailed(
					"The push remote changed. Review the destination again.")
			}
			let destination = String(command.destinationReference.dropFirst("refs/heads/".count))
			let reviewedHash = remote.branches.first { $0.name == destination }?.hash
			let isConfiguredUpstream =
				branch.upstreamRemoteName == command.remoteName
				&& branch.upstreamRemoteReference == command.destinationReference
			let expectedHash = (isConfiguredUpstream ? branch.customUpstreamHash : nil) ?? reviewedHash
			if let expectedHash {
				try await requestValidateForcePushHistory(
					expecting: expectedHash, from: command.sourceReference, at: repositoryURL)
			}
			try await requestPinnedPush(
				remote: command.remoteName, urls: remote.effectivePushURLs,
				lease: "\(command.destinationReference):\(expectedHash ?? "")",
				refspec: "\(branch.hash):\(command.destinationReference)", at: repositoryURL)
			if case .setUpstream = target {
				do {
					try await commands.requestModifyConfiguration(at: repositoryURL) { configuration in
						guard
							try await commands.requestRemoteURLs(
								named: command.remoteName, usesPushURL: true, at: repositoryURL)
								== remote.effectivePushURLs
						else {
							throw GitRepositoryError.commandFailed("The remote changed while pushing.")
						}
						try await commands.requestSetConfigurationValue(
							command.remoteName, for: "branch.\(branch.name).remote", in: configuration,
							at: repositoryURL)
						try await commands.requestSetConfigurationValue(
							command.destinationReference, for: "branch.\(branch.name).merge",
							in: configuration, at: repositoryURL)
					}
				} catch {
					throw GitRepositoryError.commandFailed(
						"The push completed, but the upstream could not be saved. \(error.localizedDescription)"
					)
				}
			}
		}
	}

	@discardableResult public func requestPushTags(remote name: String, at repositoryURL: URL)
		async throws -> String?
	{
		try await commands.requestEnsureIdle(at: repositoryURL)
		let urls = try await commands.requestRemoteURLs(
			named: name, usesPushURL: true, at: repositoryURL)
		guard !urls.isEmpty, !urls.contains(where: GitRemoteURLValidator.containsEmbeddedCredential)
		else {
			throw GitRepositoryError.invalidRemoteURL
		}
		var completed: [String] = []
		var rejected: [String] = []
		for (index, url) in urls.enumerated() {
			do {
				let endpoint = commands.pinnedEndpoint(url)
				let result = try await runner.requestRun(
					arguments: ["push", "--porcelain", "--tags", "--", endpoint.name],
					at: repositoryURL, environment: endpoint.environment,
					acceptedTerminationStatuses: [0, 1, 128],
					isNetworkOperation: true, requiresSSHTrustScope: GitRemoteURLValidator.isSSHRemote(url))
				let report = GitPushReport(result)
				if result.terminationStatus == 0 || !report.completed.isEmpty {
					completed.append(
						"\(url) — \(report.completed.isEmpty ? "Tags are up to date." : report.completed.joined(separator: ", "))"
					)
				}
				if !report.rejected.isEmpty {
					rejected.append("\(url) — \(report.rejected.joined(separator: ", "))")
				}
			} catch is CancellationError {
				try Task.checkCancellation()
				guard !completed.isEmpty else { throw CancellationError() }
				rejected.append("\(url) — authentication cancelled.")
				rejected.append(
					contentsOf: urls.dropFirst(index + 1).map {
						"\($0) — not attempted."
					})
				break
			} catch {
				rejected.append("\(url) — \(error.localizedDescription)")
			}
		}
		guard !rejected.isEmpty else { return nil }
		let summary = (completed + rejected).joined(separator: "\n\n")
		if completed.isEmpty { throw GitRepositoryError.commandFailed(summary) }
		return summary
	}

	private func requestPinnedPush(
		remote: String, urls: [String], lease: String, refspec: String,
		trackingRefspecs: [String]? = nil, at repositoryURL: URL
	) async throws {
		let current = try await commands.requestRemoteURLs(
			named: remote, usesPushURL: true, at: repositoryURL)
		guard !urls.isEmpty, urls == current,
			!urls.contains(where: GitRemoteURLValidator.containsEmbeddedCredential)
		else {
			throw GitRepositoryError.commandFailed("The push destination changed. Review it again.")
		}
		let alias = "pluminon-push-\(UUID().uuidString)"
		let mappings: [String]
		if let trackingRefspecs {
			mappings = trackingRefspecs
		} else {
			mappings = try await runner.requestRun(
				arguments: ["config", "-z", "--get-all", "remote.\(remote).fetch"], at: repositoryURL,
				acceptedTerminationStatuses: [0, 1]
			).standardOutput.split(separator: "\0").map(String.init)
		}
		var settings = mappings.map { ("remote.\(alias).fetch", $0) }
		for (index, url) in urls.enumerated() {
			let address = "\(alias)-\(index)"
			settings.append(("remote.\(alias).url", address))
			settings.append(("url.\(url).insteadOf", address))
		}
		_ = try await runner.requestRun(
			arguments: ["push", "--force-with-lease=\(lease)", "--", alias, refspec],
			at: repositoryURL, environment: commands.gitConfigurationEnvironment(settings),
			isNetworkOperation: true,
			requiresSSHTrustScope: urls.contains(where: GitRemoteURLValidator.isSSHRemote))
	}

	private func requestPushRemoteName(branchName: String, at repositoryURL: URL) async throws
		-> String?
	{
		for key in [
			"branch.\(branchName).pushRemote", "remote.pushDefault", "branch.\(branchName).remote",
		] {
			if let name = try await requestConfigurationValue(key, at: repositoryURL) { return name }
		}
		return nil
	}

	private func requestConfigurationValue(_ key: String, at repositoryURL: URL) async throws
		-> String?
	{
		let result = try await runner.requestRun(
			arguments: ["config", "--get", key], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		let value = result.standardOutput.trimmingCharacters(in: .newlines)
		return value.isEmpty ? nil : value
	}

	private func requestRemoteNames(at repositoryURL: URL) async throws -> [String] {
		let result = try await runner.requestRun(arguments: ["remote"], at: repositoryURL)
		return result.standardOutput.split(whereSeparator: \.isNewline).map(String.init)
	}

	private func requestRemoteUsesSSH(
		named name: String,
		usesPushURL: Bool,
		at repositoryURL: URL
	) async throws -> Bool {
		let remoteURLs = try await commands.requestRemoteURLs(
			named: name, usesPushURL: usesPushURL, at: repositoryURL)
		guard !remoteURLs.contains(where: GitRemoteURLValidator.containsEmbeddedCredential) else {
			throw GitRepositoryError.invalidRemoteURL
		}
		return remoteURLs.contains(where: GitRemoteURLValidator.isSSHRemote)
	}

	private func requestPushCommand(for target: GitPushTarget, at repositoryURL: URL) async throws
		-> (
			arguments: [String], remoteName: String, sourceReference: String, destinationReference: String
		)
	{
		switch target {
		case .upstream(let branchName, let selectedRemoteName):
			guard
				let branch = try await commands.requestBranches(at: repositoryURL).first(
					where: \.isCurrent),
				branchName == nil || branch.name == branchName,
				branch.upstream != nil,
				let upstreamRemote = try await requestConfigurationValue(
					"branch.\(branch.name).remote", at: repositoryURL),
				let upstreamReference = try await requestConfigurationValue(
					"branch.\(branch.name).merge", at: repositoryURL),
				upstreamReference.hasPrefix("refs/heads/")
			else {
				throw GitRepositoryError.commandFailed(
					"현재 브랜치의 push 대상을 확인할 수 없습니다. 브랜치와 upstream 설정을 확인해 주세요.")
			}
			let remoteName: String
			if let selectedRemoteName {
				guard try await requestRemoteNames(at: repositoryURL).contains(selectedRemoteName) else {
					throw GitRepositoryError.commandFailed("The selected remote no longer exists.")
				}
				remoteName = selectedRemoteName
			} else {
				remoteName =
					try await requestPushRemoteName(branchName: branch.name, at: repositoryURL)
					?? upstreamRemote
			}
			let source = "refs/heads/\(branch.name)"
			let destination = remoteName == upstreamRemote ? upstreamReference : source
			return (
				["push", "--", remoteName, "\(source):\(destination)"], remoteName, source, destination
			)
		case .setUpstream(let remoteName, let branchName):
			guard
				try await worktree.requestHeadBranchReference(at: repositoryURL)
					== "refs/heads/\(branchName)"
			else {
				throw GitRepositoryError.commandFailed(
					"The current branch changed. Review it before pushing.")
			}
			let reference = "refs/heads/\(branchName)"
			return (
				["push", "--set-upstream", "--", remoteName, "\(reference):\(reference)"],
				remoteName, reference, reference
			)
		}
	}

	private func requestValidateForcePushHistory(
		expecting remoteHash: String, from source: String, at repositoryURL: URL
	) async throws {
		let currentHash = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "\(source)^{commit}"], at: repositoryURL
		).standardOutput.trimmingCharacters(in: .newlines)
		let reflog = try await runner.requestRun(
			arguments: ["reflog", "show", "--format=%H", source], at: repositoryURL)
		var seen: Set<String> = []
		let hashes =
			([currentHash] + reflog.standardOutput.split(whereSeparator: \.isNewline).map(String.init))
			.filter { seen.insert($0).inserted }
		for start in stride(from: 0, to: hashes.count, by: 64) {
			let chunk = Array(hashes[start..<min(start + 64, hashes.count)])
			let bases = try await runner.requestRun(
				arguments: ["merge-base", "--all", remoteHash] + chunk, at: repositoryURL,
				acceptedTerminationStatuses: [0, 1])
			if bases.standardOutput.split(whereSeparator: \.isNewline).contains(Substring(remoteHash)) {
				return
			}
		}
		throw GitRepositoryError.commandFailed(
			"The remote branch contains commits that have not been included in this local branch. Pull and review them before force pushing."
		)
	}

	public func requestFetch(
		remote name: String, at repositoryURL: URL, allowsUserInteraction: Bool
	) async throws {
		try await requestFetch(
			remote: name, reference: nil, at: repositoryURL,
			allowsUserInteraction: allowsUserInteraction)
	}
}

extension LocalGitSyncRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitSyncRepository {
		Self(runner: runner)
	}
}
