import DataGitProcessInterface
import Foundation
import SharedRepositoryStateInterface
import Testing

@testable import CoreGitCredential
@testable import DomainRepositoryChanges
@testable import DomainRepositoryCommit
@testable import DomainRepositoryStashes

struct RepositoryStashesUseCaseTests {
	private final class Context: Sendable {
		let url: URL
		let repository: GitRepositoryFixture
		let useCase: DefaultRepositoryStashesUseCase

		init(url: URL, repository: GitRepositoryFixture) {
			self.url = url
			self.repository = repository
			useCase = DefaultRepositoryStashesUseCase(
				repository: repository.stashes, loadSnapshot: repository.contentUseCase.loadSnapshot)
		}

		deinit { try? FileManager.default.removeItem(at: url) }
	}

	@Test
	func aNoOpPushReturnsTheCurrentUntrackedChanges() async throws {
		let context = try makeContext()
		let untracked = context.url.appending(path: "draft.txt")
		try Data("draft".utf8).write(to: untracked)

		let result = try await context.useCase.createStash(
			message: "draft", includeUntracked: false, at: context.url)

		#expect(result.outcome == .nothingToSave)
		#expect(result.snapshot.stashes.isEmpty)
		#expect(result.snapshot.changes.map(\.path) == ["draft.txt"])
		#expect(result.snapshot.changes.first?.workingTreeState == .untracked)
	}

	@Test(arguments: ["apply", "pop"])
	func aPartiallyAppliedStashReturnsTheActualWorkingTree(operation: String) async throws {
		let context = try makeContext()
		let untracked = context.url.appending(path: "draft.txt")
		try Data("saved draft".utf8).write(to: untracked)
		let selected = try await push(in: context)
		try Data("local draft".utf8).write(to: untracked)

		let result =
			try await
			(operation == "pop"
			? context.useCase.popStash(selected, at: context.url)
			: context.useCase.applyStash(selected, at: context.url))

		guard case .failed(let message) = result.outcome else {
			Issue.record("Expected a partial failure, got \(result.outcome)")
			return
		}
		#expect(!message.isEmpty)
		#expect(result.snapshot.stashes == [selected])
		#expect(Set(result.snapshot.changes.map(\.path)) == ["draft.txt", "tracked.txt"])
		#expect(
			result.snapshot.changes.contains { $0.path == "tracked.txt" && $0.hasWorkingTreeChange })
		#expect(!result.snapshot.operationState.hasConflicts)
		#expect(try String(contentsOf: untracked, encoding: .utf8) == "local draft")
	}

	@Test
	func aConflictedPopReturnsTheConflictsAndTheRetainedStash() async throws {
		let context = try makeContext()
		let selected = try await push(in: context)
		try Data("diverged\n".utf8).write(to: context.url.appending(path: "tracked.txt"))
		try runGit(["add", "tracked.txt"], at: context.url)
		try runGit(["commit", "-m", "diverge"], at: context.url)

		let result = try await context.useCase.popStash(selected, at: context.url)

		#expect(result.outcome == .conflicted)
		#expect(result.snapshot.operationState.hasConflicts)
		#expect(result.snapshot.stashes == [selected])
		#expect(result.snapshot.operationState.conflicts.map(\.path) == ["tracked.txt"])
	}

	@Test
	func aSuccessfulPopReturnsTheAppliedChangesWithoutTheStash() async throws {
		let context = try makeContext()
		let selected = try await push(in: context)

		let result = try await context.useCase.popStash(selected, at: context.url)

		#expect(result.outcome == .completed)
		#expect(result.snapshot.stashes.isEmpty)
		#expect(result.snapshot.changes.map(\.path) == ["tracked.txt"])
		#expect(!result.snapshot.operationState.hasConflicts)
		#expect(
			try String(contentsOf: context.url.appending(path: "tracked.txt"), encoding: .utf8)
				== "saved\n")
	}

	@Test
	func oneMissingTagObjectDoesNotBlockChangesOrCommitRefresh() async throws {
		let context = try makeContext()
		let tag = context.url.appending(path: ".git/refs/tags/old-release")
		try Data("1111111111111111111111111111111111111111\n".utf8).write(to: tag)
		let tracked = context.url.appending(path: "tracked.txt")
		try Data("updated\n".utf8).write(to: tracked)
		let content = context.repository.contentUseCase
		let before = try await content.loadSnapshot(at: context.url)
		#expect(before.historyWarning != nil)
		#expect(before.tagsWarning != nil)
		#expect(before.changes.map(\.path) == ["tracked.txt"])
		#expect(before.commits.count == 1)
		#expect(!before.branches.isEmpty)

		let changes = DefaultRepositoryChangesUseCase(
			repository: context.repository.changes, loadSnapshot: content.loadSnapshot)
		_ = try await changes.stage(before.changes, at: context.url)
		let commit = DefaultRepositoryCommitUseCase(
			repository: context.repository.commit, loadSnapshot: content.loadSnapshot)
		let result = try await commit.commit(
			subject: "Update", body: "", amending: nil, at: context.url)
		let after = try #require(result.snapshot)
		#expect(after.changes.isEmpty)
		#expect(after.commits.first?.subject == "Update")
		#expect(after.tagsWarning != nil)
	}

	private func makeContext() throws -> Context {
		let url = FileManager.default.temporaryDirectory.appending(
			path: "PluminonStashesUseCase-\(UUID().uuidString)")
		try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
		let configuration = url.appending(path: ".git/app.config")
		let context = Context(
			url: url,
			repository: GitRepositoryFixture(
				configuration: GitProcessConfiguration(globalConfigurationURL: configuration)))
		try runGit(["init", "--quiet"], at: url)
		try GitIdentityConfiguration(name: "Review", email: "review@example.com").save(
			to: configuration)
		try Data("base\n".utf8).write(to: url.appending(path: "tracked.txt"))
		try runGit(["add", "tracked.txt"], at: url)
		try runGit(["commit", "-m", "initial"], at: url)
		return context
	}

	private func push(in context: Context) async throws -> GitStash {
		try Data("saved\n".utf8).write(to: context.url.appending(path: "tracked.txt"))
		let result = try await context.useCase.createStash(
			message: "saved", includeUntracked: true, at: context.url)
		#expect(result.outcome == .completed)
		return try #require(result.snapshot.stashes.first)
	}

	private func runGit(_ arguments: [String], at url: URL) throws {
		let process = Process()
		process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
		process.arguments =
			[
				"-C", url.path, "-c", "user.name=Review", "-c", "user.email=review@example.com",
				"-c", "commit.gpgSign=false", "-c", "core.hooksPath=/dev/null",
			] + arguments
		process.standardOutput = FileHandle.nullDevice
		process.standardError = FileHandle.nullDevice
		try process.run()
		process.waitUntilExit()
		try #require(process.terminationStatus == 0)
	}
}
