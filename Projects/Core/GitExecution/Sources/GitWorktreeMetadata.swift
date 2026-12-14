import CoreGitExecutionInterface
import CryptoKit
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
		try await requestState(at: repositoryURL).state
	}

	public func requestReviewedState(at repositoryURL: URL) async throws
		-> (state: RepositoryOperationState, review: RepositorySnapshot.CommitReview)
	{
		async let entries = runner.requestRun(
			arguments: ["ls-files", "--stage", "-z"], at: repositoryURL)
		let (state, branch, head) = try await requestState(at: repositoryURL)
		let fingerprint = try await SHA256.hash(data: entries.standardOutputData)
		let review = RepositorySnapshot.CommitReview(
			branchReference: branch, headHash: head,
			indexFingerprint: fingerprint.map { String(format: "%02x", $0) }.joined(),
			operation: state.operation)
		return (state, review)
	}

	private func requestState(at repositoryURL: URL) async throws
		-> (state: RepositoryOperationState, branch: String?, head: String?)
	{
		async let statusResult = runner.requestRun(
			arguments: ["status", "--porcelain=v2", "--branch", "-z"],
			at: repositoryURL,
			environment: ["GIT_OPTIONAL_LOCKS": "0"]
		)
		async let gitDirectory = requestWorktreeGitDirectory(at: repositoryURL)
		let (status, directory) = try await (statusResult, gitDirectory)
		let statusRecords = try status.validatedOutput().split(separator: "\0")
		let conflicts = GitOutputParser.parseConflicts(status.standardOutput)
		func exists(_ name: String) -> Bool {
			FileManager.default.fileExists(atPath: directory.appending(path: name).path)
		}

		let head: RepositoryHeadState =
			statusRecords.contains("# branch.head (detached)") ? .detached : .attached
		func identity() throws -> String {
			var digest = SHA256()
			for file in [
				"HEAD", "MERGE_HEAD", "REBASE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD",
				"sequencer/head", "sequencer/todo", "rebase-merge/orig-head", "rebase-merge/onto",
				"rebase-merge/stopped-sha", "rebase-merge/git-rebase-todo", "rebase-apply/orig-head",
				"rebase-apply/onto", "rebase-apply/next", "rebase-apply/original-commit",
			] where exists(file) {
				let url = directory.appending(path: file)
				let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
				let inode = attributes[.systemFileNumber] as? NSNumber
				let created = attributes[.creationDate] as? Date
				digest.update(
					data: Data(
						"\(file)\0\(inode?.uint64Value ?? 0)\0\(created?.timeIntervalSince1970 ?? 0)\0".utf8))
				digest.update(data: try Data(contentsOf: url))
			}
			for record in statusRecords where record.hasPrefix("# branch.oid ") {
				digest.update(data: Data(record.utf8))
			}
			return Data(digest.finalize()).base64EncodedString()
		}

		let operation: RepositoryOperation?
		if exists("MERGE_HEAD") {
			operation = RepositoryOperation(kind: .merge, identity: try identity())
		} else if let rebaseDirectory = rebaseDirectory(in: directory) {
			let isApplyingMailbox =
				rebaseDirectory.lastPathComponent == "rebase-apply"
				&& exists("rebase-apply/applying")
			operation = RepositoryOperation(
				kind: isApplyingMailbox ? .applyMailbox : .rebase,
				progress: requestRebaseProgress(at: rebaseDirectory), identity: try identity()
			)
		} else if exists("CHERRY_PICK_HEAD") || firstSequencerAction(in: directory) == "pick" {
			operation = RepositoryOperation(kind: .cherryPick, identity: try identity())
		} else if exists("REVERT_HEAD") || firstSequencerAction(in: directory) == "revert" {
			operation = RepositoryOperation(kind: .revert, identity: try identity())
		} else {
			operation = nil
		}
		let state = RepositoryOperationState(head: head, operation: operation, conflicts: conflicts)
		let branchPrefix = "# branch.head "
		let hashPrefix = "# branch.oid "
		guard
			let name = statusRecords.first(where: { $0.hasPrefix(branchPrefix) })?.dropFirst(
				branchPrefix.count),
			let oid = statusRecords.first(where: { $0.hasPrefix(hashPrefix) })?.dropFirst(
				hashPrefix.count)
		else { throw GitRepositoryError.invalidOutput }
		return (
			state, state.isDetached ? nil : "refs/heads/" + name, oid == "(initial)" ? nil : String(oid)
		)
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
