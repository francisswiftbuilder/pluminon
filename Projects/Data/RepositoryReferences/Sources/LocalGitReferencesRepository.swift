import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryReferencesInterface
import DomainRepositoryReferencesInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitReferencesRepository: GitReferencesRepository, GitReferencesRepositoryFactory
{
	private let commands: GitRepositoryCommands
	private let fetchRemote: @Sendable (String, URL, Bool) async throws -> Void

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(
		runner: any GitCommandRunning,
		fetchRemote: @escaping @Sendable (String, URL, Bool) async throws -> Void
	) {
		commands = GitRepositoryCommands(runner: runner)
		self.fetchRemote = fetchRemote
	}

	public func requestBranches(at repositoryURL: URL) async throws -> [GitBranch] {
		try await commands.requestBranches(at: repositoryURL)
	}

	public func requestSwitchBranch(named name: String, at repositoryURL: URL) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestEnsureIdle(at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: ["switch", "--no-guess", "--no-overwrite-ignore", "--", name],
				at: repositoryURL, allowsLFSDownloads: true)
		}
	}

	public func requestCreateBranch(named name: String, at repositoryURL: URL) async throws {
		try await requestCreateBranch(named: name, from: .head, checkout: true, at: repositoryURL)
	}

	public func requestCreateBranch(
		named name: String,
		from commitHash: String,
		at repositoryURL: URL
	) async throws {
		try await requestCreateBranch(
			named: name, from: .commit(commitHash), checkout: true, at: repositoryURL)
	}

	public func requestCreateBranch(
		named name: String, from source: GitBranchCreationSource, checkout: Bool, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			try await commands.requestValidateAvailableReference(
				name, prefix: "refs/heads/", at: repositoryURL)
			let branchName = try await runner.requestRun(
				arguments: ["check-ref-format", "--branch", name], at: repositoryURL,
				acceptedTerminationStatuses: [0, 128])
			guard branchName.terminationStatus == 0 else {
				throw GitRepositoryError.commandFailed("Enter a valid branch name. HEAD is reserved.")
			}
			let start: String?
			let tracking: [String]
			switch source {
			case .head:
				start = nil
				tracking = []
			case .commit(let hash):
				start = hash
				tracking = []
			case .remoteBranch(let branch):
				let reference = "refs/remotes/\(branch.fullName)"
				let configuration = try await commands.requestRemoteConfigurationOutput(at: repositoryURL)
				guard let remoteReference = branch.remoteReference,
					let mapped = GitFetchRefspec.sourceBranch(
						for: reference, in: GitFetchRefspec.parseConfiguration(configuration)),
					mapped.remote == branch.remoteName, mapped.reference == remoteReference
				else {
					throw GitRepositoryError.commandFailed(
						"This tracking reference has no verified server branch. Review the remote’s fetch mappings."
					)
				}
				start = reference
				tracking = ["--track"]
			}
			let arguments =
				checkout
				? ["switch", "--no-overwrite-ignore"] + tracking + ["-c", name]
				: ["branch"] + tracking + ["--", name]
			do {
				_ = try await runner.requestRun(
					arguments: arguments + [start].compactMap { $0 },
					at: repositoryURL, allowsLFSDownloads: checkout)
			} catch GitRepositoryError.commandFailed(let message) {
				if checkout, message.contains("would be overwritten") {
					throw GitRepositoryError.referenceOperationFailed(
						message: "Commit or stash your changes before switching branches.",
						details: message)
				}
				if case .remoteBranch = source, message.contains("invalid reference") {
					throw GitRepositoryError.referenceOperationFailed(
						message:
							"The remote tracking branch is unavailable. Fetch the remote and select a branch again.",
						details: message)
				}
				throw GitRepositoryError.commandFailed(message)
			}
		}
	}

	public func requestCheckoutCommit(_ commitHash: String, at repositoryURL: URL) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			guard try await commands.requestWorkingTreeChanges(at: repositoryURL).isEmpty else {
				throw GitRepositoryError.commandFailed(
					"Commit or stash your changes before checking out this commit."
				)
			}
			_ = try await runner.requestRun(
				arguments: ["switch", "--no-overwrite-ignore", "--detach", "--", commitHash],
				at: repositoryURL, allowsLFSDownloads: true
			)
		}
	}

	public func requestCreateTrackingBranch(
		named name: String,
		tracking remoteBranch: String,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestEnsureIdle(at: repositoryURL)
			let reference =
				remoteBranch.hasPrefix("refs/remotes/")
				? remoteBranch : "refs/remotes/\(remoteBranch)"
			_ = try await runner.requestRun(
				arguments: ["switch", "--no-overwrite-ignore", "--track", "-c", name, reference],
				at: repositoryURL
			)
		}
	}

	public func requestDeleteBranch(named name: String, at repositoryURL: URL) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestEnsureIdle(at: repositoryURL)
			_ = try await runner.requestRun(arguments: ["branch", "-d", "--", name], at: repositoryURL)
		}
	}

	public func requestForceDeleteBranches(_ branches: [GitBranch], at repositoryURL: URL)
		async throws -> GitBranchDeletionOutcome
	{
		guard !branches.isEmpty else { return .deleted }
		return try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestEnsureIdle(at: repositoryURL)
			let existing = try await runner.requestRun(
				arguments: ["for-each-ref", "--format=%(refname)", "refs/heads/"], at: repositoryURL)
			let existingReferences = Set(
				existing.standardOutput.split(whereSeparator: \.isNewline).map(String.init))
			var deletions: [String] = []
			for branch in branches {
				try await commands.requestValidateReference(
					branch.name, prefix: "refs/heads/", at: repositoryURL)
				guard [40, 64].contains(branch.hash.utf8.count),
					branch.hash.allSatisfy({ $0.isASCII && $0.isHexDigit }),
					branch.hash.contains(where: { $0 != "0" })
				else { throw GitRepositoryError.invalidOutput }
				let reference = "refs/heads/\(branch.name)"
				if existingReferences.contains(reference) {
					deletions.append("option no-deref\ndelete \(reference) \(branch.hash)\n")
				} else {
					deletions.append(
						"option no-deref\nverify \(reference) \(String(repeating: "0", count: branch.hash.utf8.count))\n"
					)
				}
			}
			let configuration = try await commands.requestConfigurationTransaction(at: repositoryURL)
			let branchKeys = try await runner.requestRun(
				arguments: [
					"config", "--file", configuration.stagingURL.path, "--null", "--name-only",
					"--get-regexp", "^branch\\.",
				], at: repositoryURL, acceptedTerminationStatuses: [0, 1]
			).standardOutput.split(separator: "\0")
			let sections = Set(
				branchKeys.compactMap { key in
					key.lastIndex(of: ".").map { index in
						String(key[..<index])
					}
				})
			for branch in branches where sections.contains("branch.\(branch.name)") {
				_ = try await runner.requestRun(
					arguments: [
						"config", "--file", configuration.stagingURL.path, "--remove-section",
						"branch.\(branch.name)",
					],
					at: repositoryURL)
			}
			let directory = try await commands.requestCommonGitDirectory(at: repositoryURL)
			let format = try await runner.requestRun(
				arguments: ["rev-parse", "--show-ref-format"], at: repositoryURL)
			let directories = try GitWorktreeBranchUsage.directories(in: directory)
			let locks = try GitWorktreeHeadLocks(
				directories: directories,
				reftable: format.standardOutput.trimmingCharacters(in: .newlines) == "reftable")
			defer { withExtendedLifetime(locks) {} }
			_ = try await runner.requestRun(
				arguments: ["update-ref", "--stdin"], at: repositoryURL,
				standardInput: "start\n" + deletions.joined() + "prepare\n",
				validatePreparedReferences: {
					let worktrees = try await runner.requestRun(
						arguments: ["worktree", "list", "--porcelain", "-z"], at: repositoryURL)
					guard try GitWorktreeBranchUsage.directories(in: directory) == directories else {
						throw GitRepositoryError.commandFailed(
							"A worktree changed during deletion. Review and retry.")
					}
					let inUse = try GitWorktreeBranchUsage.references(
						worktrees.standardOutput, in: directories)
					if let branch = branches.first(where: {
						let reference = "refs/heads/\($0.name)"
						return existingReferences.contains(reference) && inUse.contains(reference)
					}) {
						throw GitRepositoryError.commandFailed(
							"The branch “\(branch.name)” is in use by a worktree. Switch branches or finish the Git operation there first."
						)
					}
				})
			if branches.contains(where: { sections.contains("branch.\($0.name)") }) {
				do {
					try configuration.commit()
				} catch {
					return .deletedWithWarning(
						"The local branches were deleted, but their configuration could not be removed. \(error.localizedDescription)"
					)
				}
			}
			return .deleted
		}
	}

	public func requestRenameBranch(
		named name: String,
		to newName: String,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(name, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestValidateReference(newName, prefix: "refs/heads/", at: repositoryURL)
			try await commands.requestEnsureIdle(at: repositoryURL)
			_ = try await runner.requestRun(
				arguments: ["branch", "-m", "--", name, newName], at: repositoryURL)
		}
	}

	public func requestCreateTag(
		named name: String,
		message: String,
		commitHash: String,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateAvailableReference(
				name, prefix: "refs/tags/", at: repositoryURL)
			let arguments =
				message.isEmpty
				? ["tag", "--", name, commitHash]
				: ["tag", "-a", "-m", message, "--", name, commitHash]
			_ = try await runner.requestRun(arguments: arguments, at: repositoryURL)
		}
	}

	public func requestDeleteTag(_ tag: GitTag, at repositoryURL: URL) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			try await commands.requestValidateReference(tag.name, prefix: "refs/tags/", at: repositoryURL)
			let reference = "refs/tags/\(tag.name)"
			let existing = try await runner.requestRun(
				arguments: ["for-each-ref", "--format=%(refname)", reference], at: repositoryURL)
			if existing.standardOutput.split(whereSeparator: \.isNewline).contains(Substring(reference)) {
				_ = try await runner.requestRun(
					arguments: ["update-ref", "--no-deref", "-d", reference, tag.objectHash],
					at: repositoryURL)
				return
			}
			_ = try await runner.requestRun(
				arguments: ["update-ref", "--stdin"], at: repositoryURL,
				standardInput: "option no-deref\nverify \(reference)\n")
		}
	}

	public func requestValidateRemoteBranchDeletion(_ branch: GitRemoteBranch, at repositoryURL: URL)
		async throws
	{
		let reference = try await requestRemoteDeletionReference(branch, at: repositoryURL)
		for url in branch.pushURLs {
			if let actual = try await requestAdvertisedReference(
				reference, atEndpoint: url, repositoryURL: repositoryURL),
				actual != branch.hash
			{
				throw GitRepositoryError.commandFailed(
					"The branch on \(url) changed. Fetch and review the deletion before deleting the local branches."
				)
			}
		}
	}

	private func requestRemoteDeletionReference(_ branch: GitRemoteBranch, at repositoryURL: URL)
		async throws -> String
	{
		try await commands.requestEnsureIdle(at: repositoryURL)
		let configuration = try await commands.requestRemoteConfigurationOutput(at: repositoryURL)
		let mappings = GitFetchRefspec.parseConfiguration(configuration)
		guard let reference = branch.remoteReference,
			let current = GitFetchRefspec.sourceBranch(
				for: "refs/remotes/\(branch.fullName)", in: mappings),
			current.remote == branch.remoteName, current.reference == reference
		else {
			throw GitRepositoryError.commandFailed(
				"The server branch could not be verified. Review the remote’s fetch mappings.")
		}
		try await commands.requestValidateReference(
			String(reference.dropFirst("refs/heads/".count)), prefix: "refs/heads/", at: repositoryURL)
		let urls = try await commands.requestRemoteURLs(
			named: branch.remoteName, usesPushURL: true, at: repositoryURL)
		guard !urls.isEmpty, urls == branch.pushURLs,
			!urls.contains(where: GitRemoteURLValidator.containsEmbeddedCredential)
		else {
			throw GitRepositoryError.commandFailed("The push destination changed. Review it again.")
		}
		return reference
	}

	@discardableResult public func requestDeleteRemoteBranch(
		_ branch: GitRemoteBranch, at repositoryURL: URL
	) async throws -> GitBranchDeletionOutcome {
		try await runner.withSelectedAccount {
			try await deleteRemoteBranch(branch, at: repositoryURL)
		}
	}

	private func deleteRemoteBranch(_ branch: GitRemoteBranch, at repositoryURL: URL) async throws
		-> GitBranchDeletionOutcome
	{
		let result: (completed: [String], failed: [String], separateFetchServer: Bool)
		do {
			result = try await commands.requestMutation(at: repositoryURL) {
				let reference = try await requestRemoteDeletionReference(branch, at: repositoryURL)
				let fetchURL = try await commands.requestRemoteURLs(
					named: branch.remoteName, usesPushURL: false, at: repositoryURL
				).first
				var completed: [String] = []
				var failed: [String] = []
				for url in branch.pushURLs {
					do {
						let tracking = url == fetchURL ? ["+\(reference):refs/remotes/\(branch.fullName)"] : []
						let message = try await requestDeleteAtEndpoint(
							url, reference: reference, expectedHash: branch.hash, tracking: tracking,
							at: repositoryURL)
						completed.append("\(url) — \(message)")
					} catch is CancellationError {
						try Task.checkCancellation()
						guard !completed.isEmpty else { throw CancellationError() }
						failed.append("\(url) — authentication cancelled.")
						failed.append(
							contentsOf: branch.pushURLs.dropFirst(completed.count + failed.count).map {
								"\($0) — not attempted."
							})
						break
					} catch {
						failed.append("\(url) — \(error.localizedDescription)")
					}
				}
				return (completed, failed, fetchURL.map { !branch.pushURLs.contains($0) } ?? false)
			}
		} catch {
			try Task.checkCancellation()
			if error is CancellationError { throw error }
			try? await fetchRemote(branch.remoteName, repositoryURL, false)
			throw error
		}
		var notices: [String] = []
		if !result.failed.isEmpty || result.separateFetchServer {
			notices += result.completed + result.failed
		}
		if result.separateFetchServer {
			notices.append(
				"The branch list reflects the fetch server, which is separate from the push destinations.")
		}
		do {
			try await fetchRemote(branch.remoteName, repositoryURL, result.failed.isEmpty)
		} catch is CancellationError {
			try Task.checkCancellation()
			if !result.completed.isEmpty && notices.isEmpty { notices += result.completed }
			notices.append(
				"Remote state couldn’t be refreshed. Fetch was cancelled. Use Fetch to retry the refresh."
			)
		} catch {
			try Task.checkCancellation()
			if !result.completed.isEmpty && notices.isEmpty { notices += result.completed }
			notices.append(
				"Remote state couldn’t be refreshed. Use Fetch to retry the refresh. \(error.localizedDescription)"
			)
		}
		if result.completed.isEmpty {
			throw GitRepositoryError.commandFailed(notices.joined(separator: "\n\n"))
		}
		return notices.isEmpty ? .deleted : .deletedWithWarning(notices.joined(separator: "\n\n"))
	}

	private func requestDeleteAtEndpoint(
		_ url: String, reference: String, expectedHash: String, tracking: [String],
		at repositoryURL: URL
	) async throws -> String {
		let endpoint = commands.pinnedEndpoint(url, tracking: tracking)
		let result = try await runner.requestRun(
			arguments: [
				"push", "--porcelain", "--force-with-lease=\(reference):\(expectedHash)", "--",
				endpoint.name, ":\(reference)",
			],
			at: repositoryURL, environment: endpoint.environment,
			acceptedTerminationStatuses: [0, 1, 128],
			isNetworkOperation: true, requiresSSHTrustScope: GitRemoteURLValidator.isSSHRemote(url))
		if result.terminationStatus == 0 { return "Branch deleted." }
		do {
			if try await requestAdvertisedReference(
				reference, atEndpoint: url, repositoryURL: repositoryURL, allowsUserInteraction: false)
				== nil
			{
				return "Branch already absent."
			}
		} catch {
			try Task.checkCancellation()
		}
		try Task.checkCancellation()
		throw GitRepositoryError.commandFailed(GitPushReport(result).rejected.joined(separator: "\n"))
	}

	private func requestAdvertisedReference(
		_ reference: String, atEndpoint url: String, repositoryURL: URL,
		allowsUserInteraction: Bool = true
	) async throws -> String? {
		let endpoint = commands.pinnedEndpoint(url)
		let advertised = try await runner.requestRun(
			arguments: ["ls-remote", "--refs", "--exit-code", "--", endpoint.name, reference],
			at: repositoryURL, environment: endpoint.environment, acceptedTerminationStatuses: [0, 2],
			isNetworkOperation: true, requiresSSHTrustScope: GitRemoteURLValidator.isSSHRemote(url),
			allowsUserInteraction: allowsUserInteraction)
		if advertised.terminationStatus == 2 { return nil }
		for line in advertised.standardOutput.split(whereSeparator: \.isNewline) {
			let fields = line.split(separator: "\t")
			if fields.count == 2, fields[1] == reference { return String(fields[0]) }
		}
		return nil
	}
}

extension LocalGitReferencesRepository {
	public static func makeRepository(
		runner: any GitCommandRunning,
		fetchRemote: @escaping @Sendable (String, URL, Bool) async throws -> Void
	) -> any GitReferencesRepository {
		Self(runner: runner, fetchRemote: fetchRemote)
	}
}
