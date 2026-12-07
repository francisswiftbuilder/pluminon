import DataGitProcessInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface
import Testing

@testable import CoreGitCredential
@testable import DataGitProcess

struct GitStashMutationTests {
	@Test(arguments: [false, true])
	func applyingOrPoppingDoesNotOverwriteAnIgnoredFile(pop: Bool) async throws {
		let context = try await makeContext()
		let file = context.url.appending(path: "local.conf")
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("saved settings\n".utf8).write(to: file)
		_ = try await run(["add", "-f", "local.conf"], in: context)
		try await context.repository.stashes.requestCreateStash(message: "settings", at: context.url)
		let stash = try #require(
			try await context.repository.content.requestStashes(at: context.url).first)
		try Data("private settings\n".utf8).write(to: file)

		await #expect(throws: GitRepositoryError.self) {
			_ =
				try await
				(pop
				? context.repository.stashes.requestPopStash(stash, restoreIndex: false, at: context.url)
				: context.repository.stashes.requestApplyStash(stash, at: context.url))
		}
		#expect(try String(contentsOf: file, encoding: .utf8) == "private settings\n")
		#expect(try await context.repository.content.requestStashes(at: context.url) == [stash])
	}

	@Test(arguments: [false, true])
	func applyingPreservesAnIgnoredFileAtAStagedRenameDestination(restoreIndex: Bool) async throws {
		let context = try await makeContext()
		try FileManager.default.createDirectory(
			at: context.url.appending(path: "old"), withIntermediateDirectories: false)
		try Data("tracked\n".utf8).write(to: context.url.appending(path: "old/tracked.txt"))
		_ = try await run(["add", "old/tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "Add tracked directory"], in: context)
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("saved settings\n".utf8).write(to: context.url.appending(path: "old/local.conf"))
		_ = try await run(["add", "-f", "old/local.conf"], in: context)
		try await context.repository.stashes.requestCreateStash(message: "settings", at: context.url)
		let stash = try #require(
			try await context.repository.content.requestStashes(at: context.url).first)
		_ = try await run(["mv", "old", "new"], in: context)
		let localFile = context.url.appending(path: "new/local.conf")
		try Data("private settings\n".utf8).write(to: localFile)

		do {
			try await context.repository.stashes.requestApplyStash(
				stash, restoreIndex: restoreIndex, at: context.url)
			Issue.record("Expected stash application to protect new/local.conf")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("new/local.conf"))
		}
		#expect(try String(contentsOf: localFile, encoding: .utf8) == "private settings\n")
		#expect(
			try await run(["diff", "--cached", "--name-status", "--find-renames"], in: context)
				== "R100\told/tracked.txt\tnew/tracked.txt")
		#expect(try await context.repository.content.requestStashes(at: context.url) == [stash])
	}

	private final class Context: Sendable {
		let url: URL
		let runner: GitProcessRunner
		let repository: GitRepositoryFixture

		init(url: URL, runner: GitProcessRunner) {
			self.url = url
			self.runner = runner
			repository = GitRepositoryFixture(runner: runner)
		}
		deinit { try? FileManager.default.removeItem(at: url) }
	}

	@Test(arguments: ["apply", "pop", "drop", "diff"])
	func aCachedStashDoesNotRetargetAfterANewerStashIsPushed(operation: String) async throws {
		let context = try await makeContext()
		let selected = try await push("selected-A", in: context)
		let newer = try await push("newer-B", in: context)
		switch operation {
		case "apply":
			try await context.repository.stashes.requestApplyStash(selected, at: context.url)
		case "pop":
			try await context.repository.stashes.requestPopStash(selected, at: context.url)
		case "drop":
			try await context.repository.stashes.requestDropStash(selected, at: context.url)
		default:
			let diff = try await context.repository.stashes.requestStashDiff(
				for: selected, at: context.url)
			#expect(diff.contains("+selected-A"))
		}
		let remaining = try await context.repository.content.requestStashes(at: context.url)
		#expect(remaining.contains { $0.hash == newer.hash })
		#expect(
			remaining.contains { $0.hash == selected.hash } == (operation != "pop" && operation != "drop")
		)
		if operation == "apply" || operation == "pop" {
			let contents = try String(
				contentsOf: context.url.appending(path: "tracked.txt"), encoding: .utf8)
			#expect(contents == "selected-A\n")
		}
	}

	@Test(arguments: [false, true])
	func externalStashWriterCannotShiftAnEntryAfterVerification(pop: Bool) async throws {
		let context = try await makeContext()
		let older = try await push("older", in: context)
		let selected = try await push("selected", in: context)
		let marker = context.url.appending(path: ".git/external-writer-rejected")
		let executable = context.url.appending(path: ".git/concurrent-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" update-ref refs/pluminon/stash-recovery/"*)
		    if /usr/bin/git -C '\(context.url.path)' -c core.filesRefLockTimeout=0 stash store -m external '\(older.hash)' 2>'\(marker.path).stderr'; then
		      exit 91
		    fi
		    /usr/bin/grep -q 'refs/stash.lock' '\(marker.path).stderr' || exit 92
		    touch '\(marker.path)'
		    ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let repository = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(
					executableURL: executable,
					globalConfigurationURL: context.url.appending(path: ".git/review.config"))))

		let outcome =
			if pop { try await repository.stashes.requestPopStash(selected, at: context.url) } else {
				try await repository.stashes.requestDropStash(selected, at: context.url)
			}

		#expect(outcome == .completed)
		#expect(FileManager.default.fileExists(atPath: marker.path))
		#expect(
			try await repository.content.requestStashes(at: context.url).map(\.hash) == [older.hash])
		#expect(
			try await run(["rev-parse", "refs/pluminon/stash-recovery/\(selected.hash)"], in: context)
				== selected.hash)
		let file = context.url.appending(path: "tracked.txt")
		#expect(try String(contentsOf: file, encoding: .utf8) == (pop ? "selected\n" : "base\n"))
		_ = try await run(["stash", "store", "-m", "external", selected.hash], in: context)
		#expect(
			try await repository.content.requestStashes(at: context.url).map(\.hash) == [
				selected.hash, older.hash,
			])
	}

	@Test(arguments: [false, true])
	func reftableStashRemainsUnchangedWhenSafeDeletionIsUnavailable(pop: Bool) async throws {
		let context = try await makeContext(referenceFormat: "reftable")
		let selected = try await push("selected", in: context)

		await #expect(throws: GitRepositoryError.self) {
			if pop {
				try await context.repository.stashes.requestPopStash(selected, at: context.url)
			} else {
				try await context.repository.stashes.requestDropStash(selected, at: context.url)
			}
		}

		#expect(try await context.repository.content.requestStashes(at: context.url) == [selected])
		let file = context.url.appending(path: "tracked.txt")
		#expect(try String(contentsOf: file, encoding: .utf8) == "base\n")
		#expect(try await run(["status", "--porcelain"], in: context).isEmpty)
		try await context.repository.stashes.requestApplyStash(selected, at: context.url)
		#expect(try String(contentsOf: file, encoding: .utf8) == "selected\n")
	}

	@Test
	func droppingAStashCannotInterleaveWithAnActivePop() async throws {
		let context = try await makeContext()
		let oldest = try await push("oldest-C", in: context)
		let selected = try await push("selected-B", in: context)
		let top = try await push("top-A", in: context)
		let stashes = try await context.repository.content.requestStashes(at: context.url)
		let selectedAtCurrentIndex = try #require(stashes.first { $0.hash == selected.hash })
		let marker = context.url.appending(path: ".git/pop-started")
		let release = context.url.appending(path: ".git/pop-release")
		let executable = context.url.appending(path: ".git/paused-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" stash pop "*|*" stash apply "*)
		    touch '\(marker.path)'
		    while [ ! -f '\(release.path)' ]; do /bin/sleep 0.01; done
		    ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let repository = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(executableURL: executable),
				credentialStore: GitCredentialPersistingStub()))
		let task = Task {
			try await repository.stashes.requestPopStash(selectedAtCurrentIndex, at: context.url)
		}
		defer {
			try? Data().write(to: release)
			task.cancel()
		}
		try await waitForFile(marker)
		await #expect(throws: GitRepositoryError.self) {
			try await repository.stashes.requestDropStash(top, at: context.url)
		}
		try Data().write(to: release)
		#expect(try await task.value == .completed)

		let remaining = try await context.repository.content.requestStashes(at: context.url)
		let contents = try String(
			contentsOf: context.url.appending(path: "tracked.txt"), encoding: .utf8)
		#expect(remaining.contains { $0.hash == oldest.hash })
		#expect(contents == "selected-B\n")
	}

	@Test(arguments: ["apply", "pop", "drop"])
	func aRemovedStashCannotTargetTheEntryThatReplacesItsIndex(operation: String) async throws {
		let context = try await makeContext()
		let selected = try await push("removed", in: context)
		try await context.repository.stashes.requestDropStash(selected, at: context.url)
		let replacement = try await push("replacement", in: context)

		await #expect(throws: GitRepositoryError.self) {
			switch operation {
			case "apply":
				try await context.repository.stashes.requestApplyStash(selected, at: context.url)
			case "pop":
				try await context.repository.stashes.requestPopStash(selected, at: context.url)
			default:
				try await context.repository.stashes.requestDropStash(selected, at: context.url)
			}
		}

		#expect(try await context.repository.content.requestStashes(at: context.url) == [replacement])
		#expect(try await context.repository.content.requestWorkingTreeChanges(at: context.url).isEmpty)
	}

	@Test
	func excludingUntrackedFilesReportsNothingToSave() async throws {
		let context = try await makeContext()
		let untracked = context.url.appending(path: "draft.txt")
		try Data("private draft".utf8).write(to: untracked)

		let excluded = try await context.repository.stashes.requestCreateStash(
			message: "draft", includeUntracked: false, at: context.url)

		#expect(excluded == .nothingToSave)
		#expect(try await context.repository.content.requestStashes(at: context.url).isEmpty)
		#expect(try String(contentsOf: untracked, encoding: .utf8) == "private draft")

		let included = try await context.repository.stashes.requestCreateStash(
			message: "draft", includeUntracked: true, at: context.url)

		#expect(included == .completed)
		#expect(try await context.repository.content.requestStashes(at: context.url).count == 1)
		#expect(!FileManager.default.fileExists(atPath: untracked.path))
	}

	@Test(arguments: ["apply", "pop"])
	func anUntrackedCollisionReportsPartialFailureAndKeepsTheStash(operation: String) async throws {
		let context = try await makeContext()
		let untracked = context.url.appending(path: "draft.txt")
		try Data("saved draft".utf8).write(to: untracked)
		let selected = try await push("saved tracked", in: context)
		try Data("local draft".utf8).write(to: untracked)

		let outcome =
			try await
			(operation == "pop"
			? context.repository.stashes.requestPopStash(selected, at: context.url)
			: context.repository.stashes.requestApplyStash(selected, at: context.url))

		guard case .failed(let message) = outcome else {
			Issue.record("Expected a partial failure, got \(outcome)")
			return
		}
		#expect(!message.isEmpty)
		#expect(try String(contentsOf: untracked, encoding: .utf8) == "local draft")
		#expect(
			try String(contentsOf: context.url.appending(path: "tracked.txt"), encoding: .utf8)
				== "saved tracked\n")
		#expect(
			try await context.repository.content.requestOperationState(at: context.url).hasConflicts
				== false)
		#expect(try await context.repository.content.requestStashes(at: context.url) == [selected])
	}

	@Test
	func aConflictedPopKeepsItsStashAndReportsConflicts() async throws {
		let context = try await makeContext()
		let selected = try await push("saved tracked", in: context)
		try Data("committed change\n".utf8).write(to: context.url.appending(path: "tracked.txt"))
		_ = try await run(["add", "tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "diverge"], in: context)

		let outcome = try await context.repository.stashes.requestPopStash(selected, at: context.url)

		#expect(outcome == .conflicted)
		#expect(
			try await context.repository.content.requestOperationState(at: context.url).hasConflicts)
		#expect(try await context.repository.content.requestStashes(at: context.url) == [selected])
	}

	@Test
	func applyingAStashRestoresTheIndexAndWorkingTreeSeparately() async throws {
		let context = try await makeContext()
		let tracked = context.url.appending(path: "tracked.txt")
		try Data("staged\n".utf8).write(to: tracked)
		_ = try await run(["add", "tracked.txt"], in: context)
		try Data("unstaged\n".utf8).write(to: tracked)
		try await context.repository.stashes.requestCreateStash(message: "split", at: context.url)
		let selected = try #require(
			try await context.repository.content.requestStashes(at: context.url).first)

		let outcome = try await context.repository.stashes.requestApplyStash(selected, at: context.url)

		#expect(outcome == .completed)
		#expect(try await run(["show", ":tracked.txt"], in: context) == "staged")
		#expect(try String(contentsOf: tracked, encoding: .utf8) == "unstaged\n")
		#expect(try await context.repository.content.requestStashes(at: context.url) == [selected])
	}

	@Test(arguments: [false, true])
	func applyingWithoutStagingRecoversWhenIndexRestorationFails(pop: Bool) async throws {
		let context = try await makeContext()
		_ = try await run(["config", "stash.index", "true"], in: context)
		let file = context.url.appending(path: "tracked.txt")
		try Data("1\n2\n3\n4\n5\n6\n".utf8).write(to: file)
		_ = try await run(["add", "tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "Set up shared lines"], in: context)
		try Data("1\n2\nsaved\n4\n5\n6\n".utf8).write(to: file)
		_ = try await run(["add", "tracked.txt"], in: context)
		try await context.repository.stashes.requestCreateStash(message: "staged edit", at: context.url)
		let stash = try #require(
			try await context.repository.content.requestStashes(at: context.url).first)
		try Data("1\n2\n3\n4\nnew base\n6\n".utf8).write(to: file)
		_ = try await run(["add", "tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "Change a different line"], in: context)
		let failed = try await context.repository.stashes.requestApplyStash(stash, at: context.url)
		guard case .failed = failed else {
			Issue.record("Expected the original index restoration to fail, got \(failed)")
			return
		}
		let recovered =
			try await
			(pop
			? context.repository.stashes.requestPopStash(stash, restoreIndex: false, at: context.url)
			: context.repository.stashes.requestApplyStash(stash, restoreIndex: false, at: context.url))
		#expect(recovered == .completed)
		#expect(try String(contentsOf: file, encoding: .utf8) == "1\n2\nsaved\n4\nnew base\n6\n")
		#expect(try await run(["diff", "--cached", "--name-only"], in: context).isEmpty)
		#expect(
			try await context.repository.content.requestStashes(at: context.url) == (pop ? [] : [stash]))
	}

	@Test
	func duplicateObjectsHaveUniqueIDsAndDropUsesTheSelectedLabel() async throws {
		let context = try await makeContext()
		let selected = try await push("selected", in: context)
		_ = try await push("intermediate", in: context)
		_ = try await run(["stash", "store", "--message", "copy", selected.hash], in: context)
		_ = try await push("intermediate-2", in: context)
		_ = try await run(["stash", "store", "--message", "copy", selected.hash], in: context)
		let before = try await context.repository.content.requestStashes(at: context.url)
		#expect(before.count == 5)
		#expect(Set(before.map(\.id)).count == 5)
		let newer = try await push("newer", in: context)

		let outcome = try await context.repository.stashes.requestDropStash(selected, at: context.url)

		#expect(outcome == .completed)
		let after = try await context.repository.content.requestStashes(at: context.url)
		#expect(after.count == 5)
		#expect(after.first?.hash == newer.hash)
		#expect(after.filter { $0.subject == "copy" }.count == 2)
		#expect(!after.contains { $0.subject == selected.subject })
	}

	@Test(arguments: [false, true])
	func imageDiffUsesTheSelectedObjectAfterItsIndexChanges(untracked: Bool) async throws {
		let context = try await makeContext()
		let image = context.url.appending(path: "image.png")
		let original = Data([0, 1, 2])
		let saved = Data([0, 3, 4])
		if !untracked {
			try original.write(to: image)
			_ = try await run(["add", "image.png"], in: context)
			_ = try await run(["commit", "-m", "image"], in: context)
		}
		try saved.write(to: image)
		let selected = try await push("selected", in: context)
		try Data([0, 5, 6]).write(to: image)
		_ = try await push("newer", in: context)

		let diff = try await context.repository.stashes.requestStashImageDiff(
			for: selected, path: "image.png", previousPath: nil, at: context.url)

		#expect(diff.before == (untracked ? nil : original))
		#expect(diff.after == saved)
	}

	@Test
	func cancellingAfterApplyKeepsTheStashAndReleasesTheMutationGuard() async throws {
		let context = try await makeContext()
		let selected = try await push("saved", in: context)
		let marker = context.url.appending(path: ".git/drop-started")
		let executable = context.url.appending(path: ".git/cancellable-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" update-ref refs/pluminon/stash-recovery/"*)
		    touch '\(marker.path)'
		    exec /bin/sleep 30
		    ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let repository = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(
					executableURL: executable, terminationGracePeriod: 0.01),
				credentialStore: GitCredentialPersistingStub()))
		let task = Task { try await repository.stashes.requestPopStash(selected, at: context.url) }
		defer { task.cancel() }
		try await waitForFile(marker)

		task.cancel()
		await #expect(throws: CancellationError.self) { try await task.value }

		#expect(try await context.repository.content.requestStashes(at: context.url) == [selected])
		#expect(
			try String(contentsOf: context.url.appending(path: "tracked.txt"), encoding: .utf8)
				== "saved\n")
		try await context.repository.changes.requestStage(path: "tracked.txt", at: context.url)
	}

	private func makeContext(referenceFormat: String = "files") async throws -> Context {
		let url = FileManager.default.temporaryDirectory.appending(
			path: "PluminonStashMutation-\(UUID().uuidString)")
		try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
		let identity = url.appending(path: ".git/review.config")
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: identity),
			credentialStore: GitCredentialPersistingStub())
		let context = Context(url: url, runner: runner)
		_ = try await runner.requestRun(
			arguments: ["init", "--quiet", "--ref-format=\(referenceFormat)"], at: url)
		try GitIdentityConfiguration(name: "Review", email: "review@example.com").save(to: identity)
		try Data("base\n".utf8).write(to: url.appending(path: "tracked.txt"))
		_ = try await runner.requestRun(arguments: ["add", "tracked.txt"], at: url)
		_ = try await runner.requestRun(arguments: ["commit", "-m", "initial"], at: url)
		return context
	}

	private func push(_ contents: String, in context: Context) async throws -> GitStash {
		try Data("\(contents)\n".utf8).write(to: context.url.appending(path: "tracked.txt"))
		try await context.repository.stashes.requestCreateStash(message: contents, at: context.url)
		return try #require(try await context.repository.content.requestStashes(at: context.url).first)
	}

	private func run(_ arguments: [String], in context: Context) async throws -> String {
		try await context.runner.requestRun(arguments: arguments, at: context.url).standardOutput
			.trimmingCharacters(in: .newlines)
	}

	private func waitForFile(_ url: URL) async throws {
		let deadline = ContinuousClock.now.advanced(by: .seconds(5))
		while !FileManager.default.fileExists(atPath: url.path) {
			guard ContinuousClock.now < deadline else {
				Issue.record("Timed out waiting for the stash command")
				throw CancellationError()
			}
			try await Task.sleep(for: .milliseconds(5))
		}
	}
}
