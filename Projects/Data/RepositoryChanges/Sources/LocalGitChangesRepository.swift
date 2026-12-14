import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryChangesInterface
import DomainRepositoryChangesInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitChangesRepository: GitChangesRepository, GitChangesRepositoryFactory {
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

	public func requestStage(path: String, at repositoryURL: URL) async throws {
		try await requestStage(paths: [path], at: repositoryURL)
	}

	public func requestStage(paths: [String], at repositoryURL: URL) async throws {
		guard !paths.isEmpty else { return }
		try await commands.requestMutation(at: repositoryURL) {
			try await updateIndex(["add"], paths: paths, at: repositoryURL)
		}
	}

	public func requestUnstage(change: WorkingTreeChange, at repositoryURL: URL) async throws {
		try await requestUnstage(changes: [change], at: repositoryURL)
	}

	public func requestUnstage(changes: [WorkingTreeChange], at repositoryURL: URL) async throws {
		guard !changes.isEmpty else { return }
		try await commands.requestMutation(at: repositoryURL) {
			let hasHead = try await worktree.requestHeadHash(at: repositoryURL) != nil
			let arguments =
				hasHead
				? ["restore", "--staged"]
				: ["rm", "--cached", "--force", "--ignore-unmatch"]
			try await updateIndex(arguments, paths: changes.flatMap(\.stagedPaths), at: repositoryURL)
		}
	}

	private func updateIndex(_ arguments: [String], paths: [String], at repositoryURL: URL)
		async throws
	{
		_ = try await runner.requestRun(
			arguments: ["--literal-pathspecs"] + arguments + [
				"--pathspec-from-file=-", "--pathspec-file-nul",
			],
			at: repositoryURL, standardInput: paths.joined(separator: "\0") + "\0")
	}

	public func requestDiscardContext(for changes: [WorkingTreeChange], at repositoryURL: URL)
		async throws -> GitDiscardContext
	{
		let currentChanges = Set(try await commands.requestWorkingTreeChanges(at: repositoryURL))
		guard !changes.isEmpty, changes.allSatisfy(currentChanges.contains) else {
			throw GitRepositoryError.commandFailed(
				"The selected files have changed. Review their changes before discarding.")
		}
		let paths = discardPaths(for: changes)
		let root = try await commands.requestRepositoryRoot(at: repositoryURL).resolvingSymlinksInPath()
		let metadata = try await discardMetadata(for: paths, at: root)
		let files = try await discardFileFingerprint(for: paths, in: root, at: root)
		return GitDiscardContext(changes: changes, fingerprint: metadata + files)
	}

	private func discardMetadata(for paths: [String], at repositoryURL: URL) async throws -> [String]
	{
		let branch = try await worktree.requestHeadBranchReference(at: repositoryURL)
		let head = try await worktree.requestHeadHash(at: repositoryURL)
		let index = try await runner.requestRun(
			arguments: ["--literal-pathspecs", "ls-files", "--stage", "-z", "--"] + paths,
			at: repositoryURL
		).standardOutput
		return [repositoryURL.path, branch ?? "", head ?? "", index]
	}

	private func discardFileFingerprint(for paths: [String], in directory: URL, at repositoryURL: URL)
		async throws -> [String]
	{
		var fingerprint: [String] = []
		var regularPaths: [String] = []
		let manager = FileManager.default
		for path in paths {
			try Task.checkCancellation()
			let fileURL = directory.appending(path: path)
			let attributes: [FileAttributeKey: Any]
			do {
				attributes = try manager.attributesOfItem(atPath: fileURL.path)
			} catch let error as CocoaError
				where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile
			{
				fingerprint.append("missing")
				continue
			}
			switch attributes[.type] as? FileAttributeType {
			case .typeRegular:
				regularPaths.append(fileURL.path)
				fingerprint.append("file \(attributes[.posixPermissions] as? Int ?? 0)")
			case .typeSymbolicLink:
				let target = try manager.destinationOfSymbolicLink(atPath: fileURL.path)
				fingerprint.append("link \(target)")
			default:
				throw GitRepositoryError.commandFailed("Only individual files can be discarded.")
			}
		}
		for start in stride(from: 0, to: regularPaths.count, by: 100) {
			let batch = regularPaths[start..<min(start + 100, regularPaths.count)]
			let hashes = try await runner.requestRun(
				arguments: ["hash-object", "--no-filters", "--"] + batch, at: repositoryURL
			).standardOutput
			fingerprint.append(hashes)
		}
		return fingerprint
	}

	public func requestDiscard(_ context: GitDiscardContext, at repositoryURL: URL) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let affectedPaths = discardPaths(for: context.changes)
			guard !affectedPaths.isEmpty else { return }
			let root = try await commands.requestRepositoryRoot(at: repositoryURL)
				.resolvingSymlinksInPath()
			let metadata = try await discardMetadata(for: affectedPaths, at: root)
			let changed = GitRepositoryError.commandFailed(
				"The selected files have changed. Review their changes before discarding.")
			guard context.fingerprint.starts(with: metadata) else { throw changed }
			let transaction = try await commands.makeDiscardTransaction(at: root)
			let selectedPaths = Set(affectedPaths)
			let trackedPaths = try await runner.requestRun(
				arguments: ["--literal-pathspecs", "ls-files", "-z", "--"] + affectedPaths, at: root
			).standardOutput.split(separator: "\0").map(String.init).filter(selectedPaths.contains)
			if !trackedPaths.isEmpty {
				_ = try await runner.requestRun(
					arguments: [
						"checkout-index", "--prefix=\(transaction.replacementsURL.path)/", "-z", "--stdin",
					],
					at: root, standardInput: trackedPaths.joined(separator: "\0") + "\0",
					allowsLFSDownloads: true
				)
			}
			do {
				for path in affectedPaths {
					try Task.checkCancellation()
					try transaction.capture(path: path)
				}
				let files = try await discardFileFingerprint(
					for: affectedPaths, in: transaction.originalsURL, at: root)
				guard metadata + files == context.fingerprint,
					try await discardMetadata(for: affectedPaths, at: root) == metadata
				else { throw changed }
				try Task.checkCancellation()
				for path in trackedPaths {
					try transaction.installReplacement(for: path)
				}
			} catch {
				guard transaction.rollback() else {
					throw GitRepositoryError.commandFailed(
						"Discard was interrupted. The remaining original files are in \(transaction.originalsURL.path).\n\n\(error.localizedDescription)"
					)
				}
				throw error
			}
			do {
				try transaction.archiveOriginals(using: commands.archiveDiscardedFiles)
			} catch {
				throw GitRepositoryError.commandFailed(
					"Changes were discarded. The original files are in \(transaction.originalsURL.path).\n\n\(error.localizedDescription)"
				)
			}
		}
	}

	private func discardPaths(for changes: [WorkingTreeChange]) -> [String] {
		Set(
			changes.flatMap { change in
				change.workingTreeState == .renamed
					? [change.path, change.previousPath].compactMap { $0 }
					: [change.path]
			}
		).sorted()
	}

	public func requestUnstageFromAmend(change: GitAmendChange, at repositoryURL: URL) async throws {
		try await requestUnstageFromAmend(changes: [change], at: repositoryURL)
	}

	public func requestUnstageFromAmend(changes: [GitAmendChange], at repositoryURL: URL) async throws
	{
		guard !changes.isEmpty else { return }
		try await commands.requestMutation(at: repositoryURL) {
			guard let base = try await commands.requestAmendBase(at: repositoryURL) else {
				throw GitRepositoryError.invalidOutput
			}
			try await updateIndex(
				["reset", base], paths: changes.flatMap(\.stagedPaths), at: repositoryURL)
		}
	}
}

extension LocalGitChangesRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitChangesRepository {
		Self(runner: runner)
	}
}
