import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryDiffInterface
import DomainRepositoryDiffInterface
import Foundation
import SharedGitDiffInterface
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct LocalGitDiffRepository: GitDiffRepository, GitDiffRepositoryFactory {
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestCommitDiff(
		for commit: GitCommit,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		return try await runner.requestRun(
			arguments: [
				"show",
				"--no-show-signature",
				"--no-notes",
				"--format=",
				"--diff-merges=first-parent",
				"--no-color",
				"--find-renames",
			] + commands.diffOptionArguments(options) + [commit.hash],
			at: repositoryURL
		).validatedOutput()
	}

	public func requestDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws
		-> String
	{
		if source == .unstaged, change.workingTreeState == .untracked {
			return try await runner.requestRun(
				arguments: ["--literal-pathspecs", "diff", "--no-index", "--no-color"]
					+ commands.diffOptionArguments(options)
					+ ["--", "/dev/null", change.path],
				at: repositoryURL,
				acceptedTerminationStatuses: [0, 1]
			).validatedOutput()
		}

		if source == .staged {
			let paths = change.stagedPaths
			return try await runner.requestRun(
				arguments: ["--literal-pathspecs", "diff", "--cached", "--no-color", "--find-renames"]
					+ commands.diffOptionArguments(options)
					+ ["--"] + paths,
				at: repositoryURL
			).validatedOutput()
		}

		return try await runner.requestRun(
			arguments: ["--literal-pathspecs", "diff", "--no-color"]
				+ commands.diffOptionArguments(options) + [
					"--", change.path,
				],
			at: repositoryURL
		).validatedOutput()
	}

	public func requestAmendDiff(
		for change: GitAmendChange,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		guard let base = try await commands.requestAmendBase(at: repositoryURL) else { return "" }
		let paths = change.stagedPaths
		return try await runner.requestRun(
			arguments: ["--literal-pathspecs", "diff", "--cached", "--no-color", "--find-renames"]
				+ commands.diffOptionArguments(options) + [base, "--"] + paths,
			at: repositoryURL
		).validatedOutput()
	}

	public func requestImageDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		let previousPath = change.previousPath ?? change.path
		switch source {
		case .staged:
			async let before = commands.requestBlobData(
				revision: "HEAD",
				path: previousPath,
				at: repositoryURL
			)
			async let after = commands.requestBlobData(
				revision: "",
				path: change.path,
				at: repositoryURL
			)
			return try await GitImageDiff(before: before, after: after)
		case .unstaged:
			async let before = commands.requestBlobData(
				revision: "",
				path: change.path,
				at: repositoryURL
			)
			async let after = requestWorkingTreeData(path: change.path, at: repositoryURL)
			return try await GitImageDiff(before: before, after: after)
		}
	}

	public func requestAmendImageDiff(
		for change: GitAmendChange,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		let base = try await commands.requestAmendBase(at: repositoryURL)
		async let before = commands.requestBlobData(
			revision: base,
			path: change.previousPath ?? change.path,
			at: repositoryURL
		)
		async let after = commands.requestBlobData(
			revision: "",
			path: change.path,
			at: repositoryURL
		)
		return try await GitImageDiff(before: before, after: after)
	}

	public func requestCommitImageDiff(
		for commit: GitCommit,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		async let before = commands.requestBlobData(
			revision: commit.parentHashes.first,
			path: previousPath ?? path,
			at: repositoryURL
		)
		async let after = commands.requestBlobData(
			revision: commit.hash,
			path: path,
			at: repositoryURL
		)
		return try await GitImageDiff(before: before, after: after)
	}

	public func requestApplyDiffLine(
		_ selection: GitDiffLineSelection,
		action: GitDiffLineAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			let applyArguments: [String]
			switch action {
			case .stage:
				applyArguments = ["apply", "--cached", "--unidiff-zero", "--whitespace=nowarn", "-"]
			case .unstage:
				applyArguments = [
					"apply",
					"--cached",
					"--reverse",
					"--unidiff-zero",
					"--whitespace=nowarn",
					"-",
				]
			}

			try await requestValidateDiff(
				expectedDiff, for: change, source: action == .stage ? .unstaged : .staged,
				options: options, at: repositoryURL)
			let patch = try GitLinePatchBuilder.makePatch(
				from: expectedDiff, selection: selection, action: action)
			_ = try await runner.requestRun(
				arguments: applyArguments,
				at: repositoryURL,
				standardInput: patch
			)
		}
	}

	public func requestApplyDiffHunk(
		_ selection: GitDiffHunkSelection,
		action: GitDiffHunkAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws {
		try await commands.requestMutation(at: repositoryURL) {
			var applyArguments: [String]
			switch action {
			case .stage:
				applyArguments = ["apply", "--cached", "--whitespace=nowarn", "-"]
			case .unstage:
				applyArguments = ["apply", "--cached", "--reverse", "--whitespace=nowarn", "-"]
			case .discard:
				applyArguments = ["apply", "--reverse", "--whitespace=nowarn", "-"]
			}

			try await requestValidateDiff(
				expectedDiff, for: change, source: action == .unstage ? .staged : .unstaged,
				options: options, at: repositoryURL)
			if options.contextLineCount == 0 { applyArguments.insert("--unidiff-zero", at: 1) }
			let patch = try GitHunkPatchBuilder.makePatch(
				from: expectedDiff, selection: selection, action: action)
			_ = try await runner.requestRun(
				arguments: applyArguments,
				at: repositoryURL,
				standardInput: patch
			)
		}
	}

	private func requestValidateDiff(
		_ expectedDiff: String,
		for change: WorkingTreeChange,
		source: GitDiffSource,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws {
		let currentDiff = try await requestDiff(
			for: change, source: source, options: options, at: repositoryURL)
		guard currentDiff.utf8.elementsEqual(expectedDiff.utf8) else {
			throw GitRepositoryError.commandFailed(
				"The diff has changed. Review the current changes before applying this action.")
		}
	}

	private func requestWorkingTreeData(path: String, at repositoryURL: URL) async throws -> Data? {
		do {
			return try await commands.requestFileContents(at: path, in: repositoryURL)
		} catch is CancellationError {
			throw CancellationError()
		} catch GitRepositoryError.fileTooLarge {
			throw GitRepositoryError.fileTooLarge
		} catch {
			return nil
		}
	}

	public func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange] {
		try await commands.requestWorkingTreeChanges(at: repositoryURL)
	}

	public func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange, at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		try await commands.requestWorkingTreeChanges(relatedTo: change, at: repositoryURL)
	}
}

extension LocalGitDiffRepository {
	public static func makeRepository(runner: any GitCommandRunning) -> any GitDiffRepository {
		Self(runner: runner)
	}
}
