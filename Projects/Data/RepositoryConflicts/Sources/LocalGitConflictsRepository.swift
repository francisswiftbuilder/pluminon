import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryConflictsInterface
import DomainRepositoryConflictsInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitConflictsRepository: GitConflictsRepository, GitConflictsRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(
		runner: any GitCommandRunning,
		archiveDiscardedFiles: @escaping @Sendable (URL) throws -> Void = {
			try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
		}
	) {
		commands = GitRepositoryCommands(runner: runner, archiveDiscardedFiles: archiveDiscardedFiles)
	}

	private func changedConflict() -> GitRepositoryError {
		.commandFailed("The conflict has changed. Review the current file before resolving it.")
	}

	private func conflictFileURL(path: String, in directory: URL) throws -> URL {
		let root = directory.resolvingSymlinksInPath().standardizedFileURL
		let url = root.appending(path: path).standardizedFileURL
		let parent = url.deletingLastPathComponent().resolvingSymlinksInPath()
		guard url.path.hasPrefix(root.path + "/"),
			parent.path == root.path || parent.path.hasPrefix(root.path + "/")
		else { throw GitRepositoryError.invalidFilePath }
		return url
	}

	private func conflictWorkingTreeData(path: String, in directory: URL) throws -> Data? {
		let url = try conflictFileURL(path: path, in: directory)
		do {
			let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
			switch attributes[.type] as? FileAttributeType {
			case .typeRegular:
				guard (attributes[.size] as? Int ?? 0) <= GitRepositoryCommands.maximumPreviewByteCount
				else {
					throw GitRepositoryError.fileTooLarge
				}
				let data = try Data(contentsOf: url)
				guard data.count <= GitRepositoryCommands.maximumPreviewByteCount else {
					throw GitRepositoryError.fileTooLarge
				}
				return data
			case .typeSymbolicLink:
				return try Data(FileManager.default.destinationOfSymbolicLink(atPath: url.path).utf8)
			default:
				throw GitRepositoryError.invalidFilePath
			}
		} catch let error as CocoaError
			where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile
		{
			return nil
		}
	}

	private func conflictWorkingTreePreview(path: String, in directory: URL) throws -> (
		data: Data?, digest: Data?
	) {
		do {
			return (try conflictWorkingTreeData(path: path, in: directory), nil)
		} catch GitRepositoryError.fileTooLarge {
			let url = try conflictFileURL(path: path, in: directory)
			let file = try FileHandle(forReadingFrom: url)
			defer { try? file.close() }
			var digest = SHA256()
			while let bytes = try file.read(upToCount: 1024 * 1024), !bytes.isEmpty {
				try Task.checkCancellation()
				digest.update(data: bytes)
			}
			return (nil, Data(digest.finalize()))
		}
	}

	public func requestResolveConflict(
		_ conflict: GitConflict,
		using resolution: GitConflictResolution,
		expecting content: GitConflictContent,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let root = try await commands.requestRepositoryRoot(at: repositoryURL)
				.resolvingSymlinksInPath()
			let indexURL = try await commands.requestIndexURL(at: root)
			let index = try GitCommitIndexTransaction(indexURL: indexURL)
			guard !content.isSubmodule, let indexEntries = content.indexEntries,
				try await requestConflictContent(for: conflict, at: root) == content
			else {
				throw changedConflict()
			}
			let path = conflict.path
			let stages: [[String]] = indexEntries.split(separator: "\0").compactMap { entry in
				guard let fields = entry.split(separator: "\t", maxSplits: 1).first?.split(separator: " "),
					fields.count == 3
				else { return nil }
				return fields.map(String.init)
			}
			guard let hash = stages.first?[1] else { throw changedConflict() }
			let stage = resolution == .ours ? "2" : "3"
			let selected = stages.first { $0.count == 3 && $0[2] == stage }
			let hasStage = resolution == .ours ? conflict.hasOurs : conflict.hasTheirs
			guard (selected != nil) == hasStage else { throw changedConflict() }
			let transaction = try await commands.makeDiscardTransaction(at: root)
			if hasStage {
				_ = try await runner.requestRun(
					arguments: [
						"checkout-index", "--stage=\(stage)",
						"--prefix=\(transaction.replacementsURL.path)/", "-z", "--stdin",
					], at: root, standardInput: path + "\0", allowsLFSDownloads: true)
			}
			try FileManager.default.copyItem(at: indexURL, to: index.temporaryIndexURL)
			var update = "0 \(String(repeating: "0", count: hash.count))\t\(path)\0"
			if let selected {
				update += "\(selected[0]) \(selected[1])\t\(path)\0"
			}
			_ = try await runner.requestRun(
				arguments: ["update-index", "-z", "--index-info"], at: root, standardInput: update,
				environment: ["GIT_INDEX_FILE": index.temporaryIndexURL.path])
			do {
				try transaction.capture(path: path)
				let original = try conflictWorkingTreePreview(path: path, in: transaction.originalsURL)
				guard original.data == content.workingTreeData,
					original.digest == content.largeWorkingTreeDigest
				else { throw changedConflict() }
				try Task.checkCancellation()
				if hasStage { try transaction.installReplacement(for: path) }
				try index.installIndex()
			} catch {
				throw commands.discardRollbackError(transaction, cause: error)
			}
			try commands.archiveOriginals(in: transaction)
		}
	}

	public func requestConflictContent(
		for conflict: GitConflict,
		at repositoryURL: URL
	) async throws -> GitConflictContent {
		let indexEntries = try await runner.requestRun(
			arguments: ["--literal-pathspecs", "ls-files", "--unmerged", "-z", "--", conflict.path],
			at: repositoryURL
		).standardOutput
		guard !indexEntries.isEmpty else { throw changedConflict() }
		if indexEntries.split(separator: "\0").contains(where: { $0.hasPrefix("160000 ") }) {
			let submodule = try conflictFileURL(path: conflict.path, in: repositoryURL)
			let head =
				FileManager.default.fileExists(atPath: submodule.appending(path: ".git").path)
				? try await worktree.requestHeadHash(at: submodule) : nil
			return GitConflictContent(
				base: nil, current: nil, incoming: nil, workingTree: nil, hunks: [],
				indexEntries: indexEntries, isSubmodule: true, submoduleHead: head)
		}
		async let baseData = requestConflictStageData(
			1,
			exists: conflict.hasBase,
			path: conflict.path,
			at: repositoryURL
		)
		async let currentData = requestConflictStageData(
			2,
			exists: conflict.hasOurs,
			path: conflict.path,
			at: repositoryURL
		)
		async let incomingData = requestConflictStageData(
			3,
			exists: conflict.hasTheirs,
			path: conflict.path,
			at: repositoryURL
		)
		let worktree = try conflictWorkingTreePreview(path: conflict.path, in: repositoryURL)
		let stageContents = try await (baseData, currentData, incomingData)
		let base = stageContents.0.flatMap { String(data: $0, encoding: .utf8) }
		let current = stageContents.1.flatMap { String(data: $0, encoding: .utf8) }
		let incoming = stageContents.2.flatMap { String(data: $0, encoding: .utf8) }
		let attribute = try await runner.requestRun(
			arguments: ["check-attr", "-z", "conflict-marker-size", "--", conflict.path],
			at: repositoryURL)
		let markerLength = attribute.standardOutput.split(separator: "\0").last.flatMap { Int($0) } ?? 7
		let workingTree = worktree.data.flatMap { String(data: $0, encoding: .utf8) }
		return GitConflictContent(
			base: base,
			current: current,
			incoming: incoming,
			workingTree: workingTree,
			hunks: workingTree.map(GitConflictMarkerParser.parse) ?? [],
			baseData: stageContents.0,
			currentData: stageContents.1,
			incomingData: stageContents.2,
			workingTreeData: worktree.data,
			indexEntries: indexEntries,
			largeWorkingTreeDigest: worktree.digest,
			markerLength: markerLength > 0 ? markerLength : 7,
			isPreviewLimited: worktree.digest != nil
				|| (conflict.hasBase && stageContents.0 == nil)
				|| (conflict.hasOurs && stageContents.1 == nil)
				|| (conflict.hasTheirs && stageContents.2 == nil)
		)
	}

	public func requestResolveConflictHunk(
		_ hunk: GitConflictHunk,
		in conflict: GitConflict,
		using resolution: GitConflictHunkResolution,
		expecting expectedContents: String,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let data = try await commands.requestFileContents(at: conflict.path, in: repositoryURL)
			guard let contents = String(data: data, encoding: .utf8) else {
				throw GitRepositoryError.invalidOutput
			}
			let hunks = GitConflictMarkerParser.parse(contents)
			guard contents == expectedContents, hunks.indices.contains(hunk.index),
				hunks[hunk.index] == hunk
			else {
				throw GitRepositoryError.commandFailed(
					"The conflict has changed. Review the current file before resolving it.")
			}
			let resolvedContents = try GitConflictMarkerParser.resolve(
				hunk.index,
				using: resolution,
				in: contents
			)
			let root = try await commands.requestRepositoryRoot(at: repositoryURL)
				.resolvingSymlinksInPath()
			let transaction = try await commands.makeDiscardTransaction(at: root)
			let path = conflict.path
			do {
				try transaction.capture(path: path)
				guard try conflictWorkingTreeData(path: path, in: transaction.originalsURL) == data else {
					throw changedConflict()
				}
				let original = transaction.originalsURL.appending(path: path)
				let attributes = try FileManager.default.attributesOfItem(atPath: original.path)
				guard attributes[.type] as? FileAttributeType == .typeRegular else {
					throw GitRepositoryError.invalidFilePath
				}
				let replacement = transaction.replacementsURL.appending(path: path)
				try FileManager.default.createDirectory(
					at: replacement.deletingLastPathComponent(), withIntermediateDirectories: true)
				try Data(resolvedContents.utf8).write(to: replacement)
				if let permissions = attributes[.posixPermissions] {
					try FileManager.default.setAttributes(
						[.posixPermissions: permissions], ofItemAtPath: replacement.path)
				}
				try Task.checkCancellation()
				try transaction.installReplacement(for: path)
			} catch {
				throw commands.discardRollbackError(transaction, cause: error)
			}
			try commands.archiveOriginals(in: transaction)
		}
	}

	public func requestMarkConflictResolved(
		_ conflict: GitConflict, expecting content: GitConflictContent, at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let root = try await commands.requestRepositoryRoot(at: repositoryURL)
				.resolvingSymlinksInPath()
			let indexURL = try await commands.requestIndexURL(at: root)
			let index = try GitCommitIndexTransaction(indexURL: indexURL)
			guard try await requestConflictContent(for: conflict, at: root) == content else {
				throw changedConflict()
			}
			try FileManager.default.copyItem(at: indexURL, to: index.temporaryIndexURL)
			_ = try await runner.requestRun(
				arguments: ["--literal-pathspecs", "add", "-A", "--", conflict.path], at: root,
				environment: ["GIT_INDEX_FILE": index.temporaryIndexURL.path])
			guard try await requestConflictContent(for: conflict, at: root) == content else {
				throw changedConflict()
			}
			try Task.checkCancellation()
			try index.installIndex()
		}
	}

	private func requestConflictStageData(
		_ stage: Int,
		exists: Bool,
		path: String,
		at repositoryURL: URL
	) async throws -> Data? {
		guard exists else { return nil }
		do {
			return try await commands.requestBlobData(
				revision: ":\(stage)", path: path, at: repositoryURL)
		} catch GitRepositoryError.fileTooLarge {
			return nil
		}
	}
}

extension LocalGitConflictsRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitConflictsRepository {
		Self(runner: runner)
	}
}
