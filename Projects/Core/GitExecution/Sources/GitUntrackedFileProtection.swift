import CoreGitExecutionInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct GitUntrackedFileProtection: Sendable {
	public let runner: any GitCommandRunning
	public let worktree: GitWorktreeMetadata

	public func checkMerge(intoHeadFrom target: String, at repositoryURL: URL) async throws {
		let untracked = try await requestUntrackedPaths(at: repositoryURL)
		guard !untracked.isEmpty else { return }
		for base in try await requestMergeBases("HEAD", target, at: repositoryURL) {
			let inferred = try await requestIntegrationRenamePaths(
				base: base, current: "HEAD", incoming: target, at: repositoryURL)
			try protectUntrackedPaths(
				untracked, destinations: inferred, operation: "Merge", at: repositoryURL)
		}
	}

	public func checkRebase(onto upstream: String, replaying head: String, at repositoryURL: URL)
		async throws
	{
		let untracked = try await requestUntrackedPaths(at: repositoryURL)
		try await requestProtectRebasePaths(
			untracked, onto: upstream, replaying: head, at: repositoryURL)
	}

	public func checkPick(
		_ commit: String, parent: Int?, reverting: Bool, at repositoryURL: URL
	) async throws {
		let untracked = try await requestUntrackedPaths(at: repositoryURL)
		guard !untracked.isEmpty else { return }
		let paths = try await requestCommitPaths([commit], at: repositoryURL)
		let inferred = try await requestPickRenamePaths(
			commit, parent: parent, reverting: reverting, at: repositoryURL)
		try protectUntrackedPaths(
			untracked, destinations: [paths] + inferred,
			operation: reverting ? "Revert" : "Cherry-pick", at: repositoryURL)
	}

	public func checkStashApplication(_ stash: GitStash, restoreIndex: Bool, at repositoryURL: URL)
		async throws
	{
		let untracked = try await requestUntrackedPaths(at: repositoryURL)
		guard !untracked.isEmpty else { return }
		let base = "\(stash.hash)^1"
		// Stash application merges against the index, including renames that are only staged.
		let indexTree = try await runner.requestRun(arguments: ["write-tree"], at: repositoryURL)
			.standardOutput.trimmingCharacters(in: .newlines)
		var destinations = try await requestIntegrationRenamePaths(
			base: base, current: indexTree, incoming: stash.hash, at: repositoryURL)
		destinations.append(
			try await requestChangedPaths(from: base, to: stash.hash, at: repositoryURL))
		if restoreIndex {
			destinations.append(
				try await requestChangedPaths(from: base, to: "\(stash.hash)^2", at: repositoryURL))
		}
		// Git already refuses to overwrite files when restoring the stash's separately saved untracked tree.
		try protectUntrackedPaths(
			untracked, destinations: destinations, operation: "Applying the stash", at: repositoryURL)
	}

	public func checkOperationAction(
		_ action: RepositoryOperationAction, for operation: RepositoryOperationKind,
		at repositoryURL: URL
	) async throws {
		if operation == .merge && action != .abort { return }
		let untracked = try await requestUntrackedPaths(at: repositoryURL)
		guard !untracked.isEmpty else { return }
		let gitDirectory = try await worktree.requestWorktreeGitDirectory(at: repositoryURL)
		let label = action == .abort ? "Aborting" : (action == .skip ? "Skipping" : "Continuing")
		var destinations: [Data] = []
		switch operation {
		case .rebase:
			guard let directory = worktree.rebaseDirectory(in: gitDirectory) else {
				throw GitRepositoryError.invalidOutput
			}
			let original = try rebaseObjectID("orig-head", in: directory)
			if action != .abort {
				let onto = try rebaseObjectID("onto", in: directory)
				try await requestProtectRebasePaths(
					untracked, onto: onto, replaying: original, at: repositoryURL)
			}
			let restoreTarget = action == .abort ? original : "HEAD"
			destinations = [try await requestTreePaths(restoreTarget, at: repositoryURL)]
		case .merge, .applyMailbox:
			if action == .abort {
				let original = try await runner.requestRun(
					arguments: ["rev-parse", "--verify", "--quiet", "ORIG_HEAD"], at: repositoryURL,
					acceptedTerminationStatuses: [0, 1])
				if original.terminationStatus == 0 {
					destinations = [try await requestTreePaths("ORIG_HEAD", at: repositoryURL)]
				}
			} else {
				destinations = [try await requestPendingMailboxPaths(in: gitDirectory, at: repositoryURL)]
				if action == .skip, try await worktree.requestHeadHash(at: repositoryURL) != nil {
					destinations.append(try await requestTreePaths("HEAD", at: repositoryURL))
				}
			}
		case .cherryPick, .revert:
			if action == .abort {
				let savedHead = gitDirectory.appending(path: "sequencer/head")
				let target =
					FileManager.default.fileExists(atPath: savedHead.path)
					? try rebaseObjectID("sequencer/head", in: gitDirectory) : "HEAD"
				destinations = [try await requestTreePaths(target, at: repositoryURL)]
			} else {
				let todo = gitDirectory.appending(path: "sequencer/todo")
				if FileManager.default.fileExists(atPath: todo.path) {
					let commits = try String(contentsOf: todo, encoding: .utf8).split(
						whereSeparator: \.isNewline
					)
					.compactMap { $0.split(separator: " ", maxSplits: 2).dropFirst().first }
					.filter { $0.allSatisfy(\.isHexDigit) }.map(String.init)
					destinations = [try await requestCommitPaths(commits, at: repositoryURL)]
					for commit in commits {
						destinations += try await requestPickRenamePaths(
							commit, parent: nil, reverting: operation == .revert, at: repositoryURL)
					}
				}
				if action == .skip {
					destinations.append(try await requestTreePaths("HEAD", at: repositoryURL))
				}
			}
		}
		try protectUntrackedPaths(
			untracked, destinations: destinations, operation: label, at: repositoryURL)
	}

	public func checkHardReset(from commitHash: String, at repositoryURL: URL)
		async throws
	{
		let root = try await worktree.requestRepositoryRoot(at: repositoryURL)
		async let target = requestTreePaths(commitHash, at: root)
		async let untracked = requestUntrackedPaths(at: root)
		try await protectUntrackedPaths(
			untracked, destinations: [target], operation: "Hard reset", at: root)
	}

	private func requestUntrackedPaths(at repositoryURL: URL) async throws -> Data {
		// Ignore rules can change as commits are replayed, so protect every local file outside the index.
		try await runner.requestRun(
			arguments: ["ls-files", "--others", "--full-name", "-z"], at: repositoryURL
		).standardOutputData
	}

	private func requestTreePaths(_ revision: String, at repositoryURL: URL) async throws -> Data {
		try await runner.requestRun(
			arguments: ["ls-tree", "-r", "--full-tree", "--name-only", "-z", revision],
			at: repositoryURL
		).standardOutputData
	}

	private func requestProtectRebasePaths(
		_ untracked: Data, onto upstream: String, replaying head: String, at repositoryURL: URL
	) async throws {
		guard !untracked.isEmpty else { return }
		async let upstreamPaths = requestTreePaths(upstream, at: repositoryURL)
		async let replayed = runner.requestRun(
			arguments: [
				"log", "--format=", "--name-only", "--no-renames", "--diff-merges=separate", "-z",
				"\(upstream)..\(head)", "--",
			], at: repositoryURL)
		let (tree, commits) = try await (upstreamPaths, replayed)
		var destinations = [tree, commits.standardOutputData]
		for base in try await requestMergeBases(head, upstream, at: repositoryURL) {
			destinations += try await requestIntegrationRenamePaths(
				base: base, current: upstream, incoming: head, replayedPaths: commits.standardOutputData,
				at: repositoryURL)
		}
		try protectUntrackedPaths(
			untracked, destinations: destinations, operation: "Rebase", at: repositoryURL)
	}

	private func requestDirectoryRenamePaths(
		from old: String, to new: String, changedPaths: Data, at repositoryURL: URL
	) async throws -> Data {
		guard !changedPaths.isEmpty else { return Data() }
		let setting = try await runner.requestRun(
			arguments: ["config", "--get", "merge.directoryRenames"], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		let value = setting.standardOutput.trimmingCharacters(in: .newlines).lowercased()
		guard
			setting.terminationStatus == 1 || ["", "true", "yes", "on", "1", "conflict"].contains(value)
		else { return Data() }
		let result = try await runner.requestRun(
			arguments: [
				"diff", "--no-ext-diff", "--find-renames", "--diff-filter=R", "--name-status", "-z", old,
				new, "--",
			],
			at: repositoryURL)
		func parent(_ name: Substring) -> Substring {
			name.lastIndex(of: "/").map { name[..<$0] } ?? ""
		}
		var renames: [Substring: Set<Substring>] = [:]
		var entries = result.standardOutput.split(separator: "\0").makeIterator()
		while let status = entries.next() {
			guard status.hasPrefix("R"), let source = entries.next(), let destination = entries.next()
			else { throw GitRepositoryError.invalidOutput }
			var sourceDirectory = parent(source)
			var destinationDirectory = parent(destination)
			while !sourceDirectory.isEmpty && sourceDirectory != destinationDirectory {
				renames[sourceDirectory, default: []].insert(destinationDirectory)
				// A move from old/sub/file to new/sub/file can also relocate the parent directory.
				guard !destinationDirectory.isEmpty,
					sourceDirectory.split(separator: "/").last
						== destinationDirectory.split(separator: "/").last
				else { break }
				sourceDirectory = parent(sourceDirectory)
				destinationDirectory = parent(destinationDirectory)
			}
		}
		guard !renames.isEmpty else { return Data() }
		let tree = try await requestTreePaths(new, at: repositoryURL)
		for entry in tree.split(separator: 0) {
			guard let path = String(data: entry, encoding: .utf8) else {
				throw GitRepositoryError.invalidOutput
			}
			var directory = parent(path[...])
			while !directory.isEmpty {
				renames.removeValue(forKey: directory)
				directory = parent(directory)
			}
		}
		var paths = Data()
		for record in changedPaths.split(separator: 0) {
			guard let name = String(data: record, encoding: .utf8) else {
				throw GitRepositoryError.invalidOutput
			}
			var directory = parent(name[...])
			while !directory.isEmpty {
				if let newDirectories = renames[directory] {
					let suffix = name.dropFirst(directory.count + 1)
					for newDirectory in newDirectories {
						let destination = newDirectory.isEmpty ? String(suffix) : "\(newDirectory)/\(suffix)"
						paths.append(contentsOf: destination.utf8)
						paths.append(0)
					}
				}
				directory = parent(directory)
			}
		}
		return paths
	}

	private func requestChangedPaths(from old: String, to new: String, at repositoryURL: URL)
		async throws -> Data
	{
		try await runner.requestRun(
			arguments: ["diff", "--no-ext-diff", "--no-renames", "--name-only", "-z", old, new, "--"],
			at: repositoryURL
		).standardOutputData
	}

	private func requestIntegrationRenamePaths(
		base: String, current: String, incoming: String, replayedPaths: Data = Data(),
		at repositoryURL: URL
	) async throws -> [Data] {
		async let left = requestChangedPaths(from: base, to: current, at: repositoryURL)
		async let right = requestChangedPaths(from: base, to: incoming, at: repositoryURL)
		let (currentChanges, incomingChanges) = try await (left, right)
		async let intoCurrent = requestDirectoryRenamePaths(
			from: base, to: current, changedPaths: incomingChanges + replayedPaths, at: repositoryURL)
		async let intoIncoming = requestDirectoryRenamePaths(
			from: base, to: incoming, changedPaths: currentChanges, at: repositoryURL)
		return try await [intoCurrent, intoIncoming]
	}

	private func requestMergeBases(_ first: String, _ second: String, at repositoryURL: URL)
		async throws -> [String]
	{
		let result = try await runner.requestRun(
			arguments: ["merge-base", "--all", first, second], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		return result.standardOutput.split(whereSeparator: \.isNewline).map(String.init)
	}

	private func requestCommitPaths(_ commits: [String], at repositoryURL: URL) async throws -> Data {
		guard !commits.isEmpty else { return Data() }
		return try await runner.requestRun(
			arguments: [
				"log", "--stdin", "--no-walk=unsorted", "--format=", "--root", "--name-only",
				"--no-renames",
				"--diff-merges=separate", "-z", "--",
			],
			at: repositoryURL, standardInput: commits.joined(separator: "\n") + "\n"
		).standardOutputData
	}

	private func requestPickRenamePaths(
		_ commit: String, parent: Int?, reverting: Bool, at repositoryURL: URL
	) async throws -> [Data] {
		let parentRevision = "\(commit)^\(parent ?? 1)"
		let base = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--quiet", "--end-of-options", parentRevision],
			at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		guard base.terminationStatus == 0 else { return [] }
		return try await requestIntegrationRenamePaths(
			base: reverting ? commit : parentRevision, current: "HEAD",
			incoming: reverting ? parentRevision : commit,
			at: repositoryURL)
	}

	private func requestPendingMailboxPaths(in gitDirectory: URL, at repositoryURL: URL) async throws
		-> Data
	{
		let directory = gitDirectory.appending(path: "rebase-apply", directoryHint: .isDirectory)
		let next = try String(contentsOf: directory.appending(path: "next"), encoding: .utf8)
		guard let current = Int(next.trimmingCharacters(in: .newlines)) else {
			throw GitRepositoryError.invalidOutput
		}
		let patches = try FileManager.default.contentsOfDirectory(atPath: directory.path)
			.filter { (Int($0) ?? 0) > current }.sorted()
		guard !patches.isEmpty else { return Data() }
		let result = try await runner.requestRun(
			arguments: ["apply", "--numstat", "--allow-empty", "-z", "--"]
				+ patches.map { directory.appending(path: $0).path },
			at: repositoryURL)
		var records = result.standardOutputData.split(separator: 0, omittingEmptySubsequences: false)
			.makeIterator()
		var paths = Data()
		while let record = records.next(), !record.isEmpty {
			let fields = record.split(separator: 0x09, maxSplits: 2, omittingEmptySubsequences: false)
			guard fields.count == 3 else { throw GitRepositoryError.invalidOutput }
			if fields[2].isEmpty {
				guard let source = records.next(), let destination = records.next() else {
					throw GitRepositoryError.invalidOutput
				}
				paths.append(contentsOf: source)
				paths.append(0)
				paths.append(contentsOf: destination)
			} else {
				paths.append(contentsOf: fields[2])
			}
			paths.append(0)
		}
		return paths
	}

	private func rebaseObjectID(_ name: String, in directory: URL) throws -> String {
		let hash = try String(contentsOf: directory.appending(path: name), encoding: .utf8)
			.trimmingCharacters(in: .newlines)
		guard hash.count == 40 || hash.count == 64, hash.allSatisfy(\.isHexDigit) else {
			throw GitRepositoryError.invalidOutput
		}
		return hash
	}

	private func protectUntrackedPaths(
		_ untracked: Data, destinations: [Data],
		operation: String, at repositoryURL: URL
	) throws {
		let isCaseSensitive =
			try repositoryURL.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey])
			.volumeSupportsCaseSensitiveNames == true
		func pathKey(_ path: String) -> String {
			isCaseSensitive
				? path : path.folding(options: .caseInsensitive, locale: Locale(identifier: "en_US_POSIX"))
		}
		func paths(in data: Data) throws -> [String] {
			try data.split(separator: 0).map { record in
				guard let path = String(data: record, encoding: .utf8) else {
					throw GitRepositoryError.invalidOutput
				}
				return path.hasSuffix("/") ? String(path.dropLast()) : path
			}
		}
		func parents(of path: String) -> [String] {
			var result: [String] = []
			var prefix = path[...]
			while let separator = prefix.lastIndex(of: "/") {
				prefix = prefix[..<separator]
				result.append(String(prefix))
			}
			return result
		}
		let targetPaths = Set(try destinations.flatMap { try paths(in: $0) }.map(pathKey))
		let targetDirectories = Set(targetPaths.flatMap(parents(of:)))

		let collisions = try paths(in: untracked).filter { path in
			let key = pathKey(path)
			let parents = parents(of: key)
			return targetPaths.contains(key) || targetDirectories.contains(key)
				|| parents.contains(where: targetPaths.contains)
		}
		if !collisions.isEmpty {
			let affectedPaths = collisions.prefix(3).joined(separator: ", ")
			throw GitRepositoryError.commandFailed(
				"\(operation) would overwrite untracked or ignored files: \(affectedPaths). Move these files before retrying."
			)
		}
	}
}
