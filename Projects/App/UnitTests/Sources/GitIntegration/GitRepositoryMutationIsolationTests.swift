import CoreGitExecutionInterface
import DataRepositoryChanges
import DataRepositoryStashes
import Foundation
import SharedGitErrorInterface
import Testing

struct GitRepositoryMutationIsolationTests {
	private struct Runner: GitCommandRunning {
		let commonDirectory: URL
		let didStartStaging: GitTestGate
		let canFinishStaging: GitTestGate

		func run(
			arguments: [String], at repositoryURL: URL, standardInput: String?,
			environment: [String: String], acceptedTerminationStatuses: Set<Int32>,
			isNetworkOperation: Bool, allowsLFSDownloads: Bool, requiresSSHTrustScope: Bool,
			allowsUserInteraction: Bool, validatePreparedReferences: (@Sendable () async throws -> Void)?
		) async throws -> GitCommandResult {
			let output: String
			switch arguments.first {
			case "rev-parse":
				output = commonDirectory.path + "\n"
			case "--literal-pathspecs" where arguments.dropFirst().first == "add":
				await didStartStaging.open()
				await canFinishStaging.wait()
				output = ""
			default:
				throw GitRepositoryError.invalidOutput
			}
			return GitCommandResult(
				terminationStatus: 0, standardOutputData: Data(output.utf8),
				standardOutput: output, standardError: "", failureDescription: nil)
		}
	}

	@Test
	func stagingAndStashingShareTheLockAcrossLinkedWorktrees() async throws {
		let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
		let didStartStaging = GitTestGate()
		let canFinishStaging = GitTestGate()
		let runner = Runner(
			commonDirectory: root.appending(path: "common.git"),
			didStartStaging: didStartStaging, canFinishStaging: canFinishStaging)
		let changes = LocalGitChangesRepository(runner: runner)
		let stashes = LocalGitStashesRepository(runner: runner)

		async let staging: Void = changes.requestStage(
			path: "file.txt", at: root.appending(path: "first"))
		await didStartStaging.wait()
		do {
			try await stashes.requestCreateStash(
				message: "review", includeUntracked: false, at: root.appending(path: "second"))
			Issue.record("Stashing acquired the lock while staging was still in progress.")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("Another operation is changing this repository."))
		} catch {
			Issue.record("Unexpected failure while waiting for the shared lock: \(error)")
		}
		await canFinishStaging.open()
		try await staging
	}
}
