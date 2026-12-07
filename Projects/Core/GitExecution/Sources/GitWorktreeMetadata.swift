import CoreGitExecutionInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface

public struct GitWorktreeMetadata: Sendable {
	public init(runner: any GitCommandRunning) {
		self.runner = runner
	}

	public let runner: any GitCommandRunning

	public func requestRepositoryRoot(at url: URL) async throws -> URL {
		do {
			let result = try await runner.requestRun(
				arguments: ["rev-parse", "--show-toplevel"],
				at: url
			)
			let path = try gitPath(from: result.standardOutputData)
			guard !path.isEmpty else { throw GitRepositoryError.invalidRepository }
			return URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
		} catch is CancellationError {
			throw CancellationError()
		} catch {
			throw GitRepositoryError.invalidRepository
		}
	}

	public func requestOperationState(at repositoryURL: URL) async throws
		-> RepositoryOperationState
	{
		async let statusResult = runner.requestRun(
			arguments: ["status", "--porcelain=v2", "--branch", "-z"],
			at: repositoryURL,
			environment: ["GIT_OPTIONAL_LOCKS": "0"]
		)
		async let gitDirectory = requestWorktreeGitDirectory(at: repositoryURL)
		let (status, directory) = try await (statusResult, gitDirectory)
		let statusRecords = status.standardOutput.split(separator: "\0")
		let conflicts = GitOutputParser.parseConflicts(status.standardOutput)
		func exists(_ name: String) -> Bool {
			FileManager.default.fileExists(atPath: directory.appending(path: name).path)
		}

		let head: RepositoryHeadState =
			statusRecords.contains("# branch.head (detached)") ? .detached : .attached
		let operation: RepositoryOperation?
		if exists("MERGE_HEAD") {
			operation = RepositoryOperation(kind: .merge)
		} else if let rebaseDirectory = rebaseDirectory(in: directory) {
			let isApplyingMailbox =
				rebaseDirectory.lastPathComponent == "rebase-apply"
				&& exists("rebase-apply/applying")
			operation = RepositoryOperation(
				kind: isApplyingMailbox ? .applyMailbox : .rebase,
				progress: requestRebaseProgress(at: rebaseDirectory)
			)
		} else if exists("CHERRY_PICK_HEAD") || firstSequencerAction(in: directory) == "pick" {
			operation = RepositoryOperation(kind: .cherryPick)
		} else if exists("REVERT_HEAD") || firstSequencerAction(in: directory) == "revert" {
			operation = RepositoryOperation(kind: .revert)
		} else {
			operation = nil
		}
		return RepositoryOperationState(head: head, operation: operation, conflicts: conflicts)
	}

	public func requestHeadHash(at repositoryURL: URL) async throws -> String? {
		let result = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--quiet", "HEAD"], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		let hash = result.standardOutput.trimmingCharacters(in: .newlines)
		return hash.isEmpty ? nil : hash
	}

	public func requestHeadBranchReference(at repositoryURL: URL) async throws -> String? {
		let result = try await runner.requestRun(
			arguments: ["symbolic-ref", "--quiet", "HEAD"], at: repositoryURL,
			acceptedTerminationStatuses: [0, 1])
		let reference = result.standardOutput.trimmingCharacters(in: .newlines)
		return reference.hasPrefix("refs/heads/") ? reference : nil
	}

	public func requestWorktreeGitDirectory(at repositoryURL: URL) async throws -> URL {
		let result = try await runner.requestRun(
			arguments: ["rev-parse", "--absolute-git-dir"], at: repositoryURL)
		return URL(fileURLWithPath: try gitPath(from: result.standardOutputData), isDirectory: true)
	}

	public func rebaseDirectory(in directory: URL) -> URL? {
		["rebase-merge", "rebase-apply"].lazy.map { directory.appending(path: $0) }
			.first { FileManager.default.fileExists(atPath: $0.path) }
	}

	private func gitPath(from output: Data) throws -> String {
		guard let path = String(data: output.dropLast(output.last == 0x0A ? 1 : 0), encoding: .utf8),
			!path.isEmpty
		else { throw GitRepositoryError.invalidOutput }
		return path
	}

	private func firstSequencerAction(in directory: URL) -> Substring? {
		(try? String(contentsOf: directory.appending(path: "sequencer/todo"), encoding: .utf8))?
			.split(whereSeparator: \.isNewline).first?.split(separator: " ").first
	}

	private func requestRebaseProgress(at directoryURL: URL) -> RepositoryOperationProgress? {
		let candidates = [("msgnum", "end"), ("next", "last")]
		for candidate in candidates {
			let currentURL = directoryURL.appending(path: candidate.0)
			let totalURL = directoryURL.appending(path: candidate.1)
			guard
				let currentValue = try? String(contentsOf: currentURL, encoding: .utf8),
				let totalValue = try? String(contentsOf: totalURL, encoding: .utf8),
				let current = Int(currentValue.trimmingCharacters(in: .whitespacesAndNewlines)),
				let total = Int(totalValue.trimmingCharacters(in: .whitespacesAndNewlines))
			else { continue }
			return RepositoryOperationProgress(current: current, total: total)
		}
		return nil
	}
}
