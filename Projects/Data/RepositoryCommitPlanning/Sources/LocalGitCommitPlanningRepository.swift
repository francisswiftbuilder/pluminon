import CoreGitExecution
import CoreGitExecutionInterface
import CryptoKit
import DataRepositoryCommitPlanningInterface
import DomainRepositoryCommitPlanningInterface
import Foundation
import SharedGitErrorInterface

public struct LocalGitCommitPlanningRepository: GitCommitPlanningRepository,
	GitCommitPlanningRepositoryFactory
{
	private let commands: GitRepositoryCommands

	private var runner: any GitCommandRunning { commands.runner }

	private var worktree: GitWorktreeMetadata { commands.worktree }

	public init(runner: any GitCommandRunning) {
		commands = GitRepositoryCommands(runner: runner)
	}

	public func requestCommitPlanInput(at repositoryURL: URL) async throws -> GitCommitPlanInput {
		try await commands.requestEnsureIdle(at: repositoryURL)
		guard let branchReference = try await worktree.requestHeadBranchReference(at: repositoryURL)
		else { throw GitCommitPlanError.repositoryChanged }
		let head = try await worktree.requestHeadHash(at: repositoryURL)
		let entries = try await runner.requestRun(
			arguments: ["ls-files", "--stage", "-z"], at: repositoryURL
		).validatedOutput()
		let changes = try await commands.requestWorkingTreeChanges(at: repositoryURL).filter(\.isStaged)
		var units: [GitCommitUnit] = []
		for change in changes {
			try Task.checkCancellation()
			let diff = try await runner.requestRun(
				arguments: [
					"--literal-pathspecs", "diff", "--cached", "--default-prefix", "--binary", "--full-index",
					"--no-ext-diff", "--no-textconv", "--no-color", "--no-renames", "--unified=0",
					"--",
				] + change.stagedPaths,
				at: repositoryURL
			).validatedOutput()
			units.append(contentsOf: try GitCommitUnitParser.parse(diff, path: change.path))
		}
		let recentMessages: [String]
		if let head {
			let messages = try await runner.requestRun(
				arguments: [
					"log", "-8", "--no-merges", "--no-show-signature", "--no-notes", "--format=%B%x00", head,
					"--",
				],
				at: repositoryURL
			).standardOutput
			recentMessages = messages.split(separator: "\0").map {
				String(
					String($0).trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.prefix(512))
			}.filter { !$0.isEmpty }
		} else {
			recentMessages = []
		}
		let currentEntries = try await runner.requestRun(
			arguments: ["ls-files", "--stage", "-z"], at: repositoryURL
		).validatedOutput()
		guard entries.utf8.elementsEqual(currentEntries.utf8),
			head == (try await worktree.requestHeadHash(at: repositoryURL)),
			branchReference == (try await worktree.requestHeadBranchReference(at: repositoryURL))
		else { throw GitCommitPlanError.repositoryChanged }
		return GitCommitPlanInput(
			headHash: head, indexFingerprint: GitCommitUnitParser.fingerprint(entries), units: units,
			recentCommitMessages: recentMessages, branchReference: branchReference)
	}

	public func requestCommitTask(
		_ task: GitCommitTask,
		expecting input: GitCommitPlanInput,
		at repositoryURL: URL
	) async throws {
		guard task.hasValidMessage, !task.unitIDs.isEmpty,
			Set(task.unitIDs).count == task.unitIDs.count,
			Set(task.unitIDs).isSubset(of: Set(input.units.map(\.id)))
		else { throw GitCommitPlanError.invalidPlan }
		try await commands.requestMutation(at: repositoryURL) {
			let indexPath = try await runner.requestRun(
				arguments: ["rev-parse", "--path-format=absolute", "--git-path", "index"],
				at: repositoryURL
			).standardOutput.trimmingCharacters(in: .newlines)
			let transaction: GitCommitIndexTransaction
			do {
				transaction = try GitCommitIndexTransaction(indexURL: URL(fileURLWithPath: indexPath))
			} catch let error as POSIXError where error.code == .EEXIST {
				throw GitRepositoryError.commandFailed(
					"Another Git process is updating staged changes. Wait for it to finish and retry.")
			}
			defer { withExtendedLifetime(transaction) {} }
			guard try await requestCommitPlanInput(at: repositoryURL) == input else {
				throw GitCommitPlanError.repositoryChanged
			}
			let environment = ["GIT_INDEX_FILE": transaction.temporaryIndexURL.path]
			_ = try await runner.requestRun(
				arguments: input.headHash.map { ["read-tree", $0] } ?? ["read-tree", "--empty"],
				at: repositoryURL, environment: environment)
			let selected = input.units.filter { task.unitIDs.contains($0.id) }
			let patch = try GitCommitUnitParser.combinedPatch(for: selected)
			_ = try await runner.requestRun(
				arguments: ["apply", "--cached", "--unidiff-zero", "--whitespace=nowarn", "-"],
				at: repositoryURL, standardInput: patch, environment: environment)
			let subject = task.subject.trimmingCharacters(in: .whitespacesAndNewlines)
			let body = task.body.trimmingCharacters(in: .whitespacesAndNewlines)
			guard try await worktree.requestHeadHash(at: repositoryURL) == input.headHash,
				try await worktree.requestHeadBranchReference(at: repositoryURL) == input.branchReference
			else {
				throw GitCommitPlanError.repositoryChanged
			}
			_ = try await runner.requestRun(
				arguments: ["commit", "--file", "-"], at: repositoryURL,
				standardInput: body.isEmpty ? subject : subject + "\n\n" + body,
				environment: environment)
		}
	}
}

extension LocalGitCommitPlanningRepository {
	public static func makeRepository(runner: any GitCommandRunning)
		-> any GitCommitPlanningRepository
	{
		Self(runner: runner)
	}
}
