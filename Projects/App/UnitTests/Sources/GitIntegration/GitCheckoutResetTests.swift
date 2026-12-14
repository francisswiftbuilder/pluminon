import DataGitProcessInterface
import DomainRepositoryOperationsInterface
import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface
import Testing

@testable import CoreGitCredential
@testable import DataGitProcess

struct GitCheckoutResetTests {
	@Test(arguments: ["merge", "rebase", "cherry-pick"], [false, true])
	func inferredDirectoryMovesProtectTheResolvedDestination(
		operation: String, automaticRenames: Bool
	) async throws {
		let context = try await makeContext()
		let first = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		if automaticRenames {
			_ = try await run(["config", "merge.directoryRenames", "true"], in: context)
		}
		let old = context.url.appending(path: "old", directoryHint: .isDirectory)
		let new = context.url.appending(path: "new", directoryHint: .isDirectory)
		try FileManager.default.createDirectory(at: old, withIntermediateDirectories: false)
		try Data("original a\n".utf8).write(to: old.appending(path: "a"))
		try Data("original b\n".utf8).write(to: old.appending(path: "b"))
		_ = try await run(["add", "old"], in: context)
		_ = try await run(["commit", "-m", "Initial directory"], in: context)
		_ = try await run(["switch", "-c", "moved"], in: context)
		_ = try await run(["mv", "old", "new"], in: context)
		_ = try await run(["commit", "-m", "Relocate directory"], in: context)
		_ = try await run(["switch", first.name], in: context)
		try Data("tracked settings\n".utf8).write(to: old.appending(path: "local.conf"))
		_ = try await run(["add", "old/local.conf"], in: context)
		_ = try await run(["commit", "-m", "Track settings"], in: context)
		let addition = try await run(["rev-parse", "HEAD"], in: context)
		if operation != "rebase" { _ = try await run(["switch", "moved"], in: context) }
		try FileManager.default.createDirectory(at: new, withIntermediateDirectories: true)
		let file = new.appending(path: "local.conf")
		try Data("new/local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("private settings\n".utf8).write(to: file)
		let branch = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		do {
			switch operation {
			case "merge":
				try await context.repository.operations.requestMergeBranch(
					named: first.name, expecting: branch, at: context.url)
			case "rebase":
				try await context.repository.operations.requestRebase(
					onto: "moved", expecting: branch, at: context.url)
			default:
				try await context.repository.operations.requestCherryPick(
					commitHash: addition, mainline: nil, at: context.url)
			}
			Issue.record("Expected the inferred path collision to stop the operation")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("new/local.conf"))
		}
		#expect(try String(contentsOf: file, encoding: .utf8) == "private settings\n")
		#expect(try await run(["rev-parse", "HEAD"], in: context) == branch.hash)
	}

	@Test
	func rebaseProtectsAFilesystemChangeMadeByThePreRebaseHook() async throws {
		let context = try await makeContext()
		let first = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		let file = context.url.appending(path: "local.conf")
		_ = try await run(["switch", "-c", "onto"], in: context)
		try Data("tracked config\n".utf8).write(to: file)
		_ = try await run(["add", "local.conf"], in: context)
		_ = try await run(["commit", "-m", "Track config"], in: context)
		_ = try await run(["switch", first.name], in: context)
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		let hooks = context.url.appending(path: ".git/check-hooks", directoryHint: .isDirectory)
		try FileManager.default.createDirectory(at: hooks, withIntermediateDirectories: false)
		let hook = hooks.appending(path: "pre-rebase")
		try "#!/bin/sh\nprintf 'generated config\\n' > local.conf\n".write(
			to: hook, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: hook.path)
		_ = try await run(["config", "core.hooksPath", hooks.path], in: context)

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.operations.requestRebase(
				onto: "onto", expecting: first, at: context.url)
		}
		#expect(try String(contentsOf: file, encoding: .utf8) == "generated config\n")
		#expect(try await run(["rev-parse", "HEAD"], in: context) == first.hash)
	}

	@Test(arguments: ["continue", "skip", "abort"], ["merge", "apply"])
	func pausedRebaseKeepsAnIgnoredFileCreatedDuringConflictRecovery(action: String, backend: String)
		async throws
	{
		let context = try await makeContext()
		let first = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		let tracked = context.url.appending(path: "tracked.txt")
		let protected = context.url.appending(path: "local.conf")
		_ = try await run(["config", "rebase.backend", backend], in: context)
		_ = try await run(["switch", "-c", "onto"], in: context)
		try Data("incoming\n".utf8).write(to: tracked)
		_ = try await run(["commit", "-a", "-m", "incoming"], in: context)
		_ = try await run(["switch", first.name], in: context)
		try Data("current\n".utf8).write(to: tracked)
		_ = try await run(["commit", "-a", "-m", "first replay"], in: context)
		try Data("tracked config\n".utf8).write(to: protected)
		_ = try await run(["add", "local.conf"], in: context)
		_ = try await run(["commit", "-m", "second replay"], in: context)
		let branch = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		try await context.repository.operations.requestRebase(
			onto: "onto", expecting: branch, at: context.url)
		#expect(
			try await context.repository.content.requestOperationState(at: context.url).hasConflicts)
		if action == "continue" {
			try Data("resolved\n".utf8).write(to: tracked)
			_ = try await run(["add", "tracked.txt"], in: context)
		}
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("private config\n".utf8).write(to: protected)
		let request: RepositoryOperationAction =
			action == "abort" ? .abort : (action == "skip" ? .skip : .continue)

		do {
			try await context.repository.operations.requestPerformOperationAction(
				request, for: .rebase, at: context.url)
			Issue.record("Expected rebase to protect local.conf")
		} catch GitRepositoryError.commandFailed(let message) {
			#expect(message.contains("local.conf"))
		}
		#expect(try String(contentsOf: protected, encoding: .utf8) == "private config\n")
		#expect(
			try await context.repository.content.requestOperationState(at: context.url).operation?.kind
				== .rebase
		)
	}

	@Test(arguments: [false, true])
	func cherryPickAndRevertPreserveIgnoredFiles(revert: Bool) async throws {
		let context = try await makeContext()
		let branch = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		let file = context.url.appending(path: "local.conf")
		if !revert { _ = try await run(["switch", "-c", "incoming"], in: context) }
		try Data("tracked configuration".utf8).write(to: file)
		_ = try await run(["add", "local.conf"], in: context)
		_ = try await run(["commit", "-m", "Track config"], in: context)
		if revert {
			_ = try await run(["rm", "local.conf"], in: context)
			_ = try await run(["commit", "-m", "Remove config"], in: context)
		}
		let change = try await run(["rev-parse", "HEAD"], in: context)
		if !revert { _ = try await run(["switch", branch.name], in: context) }
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("private config".utf8).write(to: file)

		await #expect(throws: GitRepositoryError.self) {
			if revert {
				try await context.repository.operations.requestRevert(
					commitHash: change, mainline: nil, at: context.url)
			} else {
				try await context.repository.operations.requestCherryPick(
					commitHash: change, mainline: nil, at: context.url)
			}
		}
		#expect(try String(contentsOf: file, encoding: .utf8) == "private config")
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

	@Test(arguments: ["merge", "rebase", "pull"])
	func integrationKeepsIgnoredLocalFilesWhenTheIncomingCommitTracksThem(operation: String)
		async throws
	{
		let context = try await makeContext()
		let initial = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		let file = context.url.appending(path: "local.conf")
		_ = try await run(["switch", "-c", "incoming"], in: context)
		try Data("upstream setting\n".utf8).write(to: file)
		_ = try await run(["add", "-f", "local.conf"], in: context)
		_ = try await run(["commit", "-m", "Track local.conf"], in: context)
		_ = try await run(["switch", initial.name], in: context)
		try Data("local.conf\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("private setting\n".utf8).write(to: file)
		if operation == "pull" {
			_ = try await run(["remote", "add", "origin", context.url.path], in: context)
			_ = try await run(["fetch", "origin"], in: context)
			_ = try await run(["branch", "--set-upstream-to=origin/incoming"], in: context)
		}
		let branch = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		#expect(try await context.repository.content.requestWorkingTreeChanges(at: context.url).isEmpty)

		await #expect(throws: GitRepositoryError.self) {
			switch operation {
			case "merge":
				try await context.repository.operations.requestMergeBranch(
					named: "incoming", expecting: branch, at: context.url)
			case "rebase":
				try await context.repository.operations.requestRebase(
					onto: "incoming", expecting: branch, at: context.url)
			default:
				_ = try await context.repository.sync.requestPreparePull(expecting: branch, at: context.url)
			}
		}
		#expect(try await run(["rev-parse", "HEAD"], in: context) == initial.hash)
		#expect(try String(contentsOf: file, encoding: .utf8) == "private setting\n")
	}

	@Test
	func failedReferenceUpdateRestoresTheWorkingTreeAndIndex() async throws {
		let context = try await makeContext()
		let target = try await run(["rev-parse", "HEAD"], in: context)
		let tracked = context.url.appending(path: "tracked.txt")
		try Data("committed".utf8).write(to: tracked)
		_ = try await run(["commit", "-am", "next"], in: context)
		let expected = try await resetContext(in: context)
		try Data("local".utf8).write(to: tracked)
		try Data().write(to: context.url.appending(path: ".git/ORIG_HEAD.lock"))
		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.operations.requestReset(
				to: target, mode: .hard, expecting: expected, at: context.url)
		}
		#expect(try await run(["rev-parse", "HEAD"], in: context) == expected.headHash)
		#expect(try await run(["show", ":tracked.txt"], in: context) == "committed")
		#expect(try Data(contentsOf: tracked) == Data("local".utf8))
	}

	@Test(arguments: GitResetMode.allCases)
	func resetModesPreserveTheirIndexAndWorkingTreeSemantics(mode: GitResetMode) async throws {
		let context = try await makeContext()
		let initial = try await run(["rev-parse", "HEAD"], in: context)
		let tracked = context.url.appending(path: "tracked.txt")
		try Data("updated".utf8).write(to: tracked)
		_ = try await run(["add", "tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "updated"], in: context)
		try Data("local".utf8).write(to: tracked)
		let untracked = context.url.appending(path: "unrelated.txt")
		try Data("keep".utf8).write(to: untracked)
		let expected = try await resetContext(in: context)

		try await context.repository.operations.requestReset(
			to: initial, mode: mode, expecting: expected, at: context.url)

		let head = try await run(["rev-parse", "HEAD"], in: context)
		let indexed = try await run(["show", ":tracked.txt"], in: context)
		let contents = try String(contentsOf: tracked, encoding: .utf8)
		#expect(head == initial)
		#expect(indexed == (mode == .soft ? "updated" : "base"))
		#expect(contents == (mode == .hard ? "base" : "local"))
		#expect(try String(contentsOf: untracked, encoding: .utf8) == "keep")
	}

	@Test
	func hardResetPreservesAFileCreatedAfterItsCollisionCheck() async throws {
		let context = try await makeContext()
		let file = context.url.appending(path: "new.txt")
		try Data("historical\n".utf8).write(to: file)
		_ = try await run(["add", "--", "new.txt"], in: context)
		_ = try await run(["commit", "-m", "historical file"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["rm", "--", "new.txt"], in: context)
		_ = try await run(["commit", "-m", "remove historical file"], in: context)
		_ = try await run(["update-ref", "ORIG_HEAD", target], in: context)
		let tracked = context.url.appending(path: "tracked.txt")
		try Data("pending edit".utf8).write(to: tracked)
		let expected = try await resetContext(in: context)
		let indexURL = context.url.appending(path: ".git/index")
		let index = try Data(contentsOf: indexURL)
		let executable = context.url.appending(path: ".git/concurrent-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" checkout-index "*) printf 'external save' > '\(file.path)' || exit 91 ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let repository = GitRepositoryFixture(
			runner: GitProcessRunner(configuration: GitProcessConfiguration(executableURL: executable)))

		await #expect(throws: GitRepositoryError.self) {
			try await repository.operations.requestReset(
				to: target, mode: .hard, expecting: expected, at: context.url)
		}

		#expect(try String(contentsOf: file, encoding: .utf8) == "external save")
		#expect(try String(contentsOf: tracked, encoding: .utf8) == "pending edit")
		#expect(try Data(contentsOf: indexURL) == index)
		#expect(try await resetContext(in: context) == expected)
		#expect(try await run(["rev-parse", "ORIG_HEAD"], in: context) == target)
	}

	@Test(arguments: [false, true])
	func hardResetRestoresTrackedPathsAcrossFileAndDirectoryTransitions(directoryTarget: Bool)
		async throws
	{
		let context = try await makeContext()
		let top = "shape"
		let deep = "\(top)/nested/value.txt"
		let targetPath = directoryTarget ? deep : top
		let currentPath = directoryTarget ? top : deep
		let targetFile = context.url.appending(path: targetPath)
		let currentFile = context.url.appending(path: currentPath)
		try FileManager.default.createDirectory(
			at: targetFile.deletingLastPathComponent(), withIntermediateDirectories: true)
		try Data("historical".utf8).write(to: targetFile)
		_ = try await run(["add", "--", targetPath], in: context)
		_ = try await run(["commit", "-m", "historical shape"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["rm", "--", targetPath], in: context)
		try FileManager.default.createDirectory(
			at: currentFile.deletingLastPathComponent(), withIntermediateDirectories: true)
		try Data("latest".utf8).write(to: currentFile)
		_ = try await run(["add", "--", currentPath], in: context)
		_ = try await run(["commit", "-m", "current shape"], in: context)
		let expected = try await resetContext(in: context)

		try await context.repository.operations.requestReset(
			to: target, mode: .hard, expecting: expected, at: context.url)

		#expect(try await run(["rev-parse", "HEAD"], in: context) == target)
		#expect(try await run(["show", ":\(targetPath)"], in: context) == "historical")
		#expect(try String(contentsOf: targetFile, encoding: .utf8) == "historical")
		#expect(try await run(["status", "--porcelain"], in: context).isEmpty)
	}

	@Test
	func hardResetKeepsSparseCheckoutPathsOutsideTheWorkingTree() async throws {
		let context = try await makeContext()
		let included = context.url.appending(path: "selected/included.txt")
		let excluded = context.url.appending(path: "omitted/excluded.txt")
		for file in [included, excluded] {
			try FileManager.default.createDirectory(
				at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
			try Data("historical".utf8).write(to: file)
		}
		_ = try await run(["add", "selected", "omitted"], in: context)
		_ = try await run(["commit", "-m", "historical paths"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		try Data("latest".utf8).write(to: included)
		_ = try await run(["rm", "omitted/excluded.txt"], in: context)
		_ = try await run(["commit", "-am", "update sparse paths"], in: context)
		_ = try await run(["sparse-checkout", "set", "selected"], in: context)
		let expected = try await resetContext(in: context)

		try await context.repository.operations.requestReset(
			to: target, mode: .hard, expecting: expected, at: context.url)

		#expect(try await run(["rev-parse", "HEAD"], in: context) == target)
		#expect(try await run(["show", ":omitted/excluded.txt"], in: context) == "historical")
		#expect(
			try await run(["ls-files", "-t", "--", "omitted/excluded.txt"], in: context)
				== "S omitted/excluded.txt")
		#expect(!FileManager.default.fileExists(atPath: excluded.path))
		#expect(try String(contentsOf: included, encoding: .utf8) == "historical")
		#expect(try await run(["status", "--porcelain"], in: context).isEmpty)
	}

	@Test(arguments: ["same", "parent", "child", "ignored", "newline"])
	func hardResetRejectsUntrackedPathCollisionsWithoutChangingTheRepository(kind: String)
		async throws
	{
		let context = try await makeContext()
		let targetPath =
			kind == "parent" ? "folder/file.txt" : kind == "newline" ? "data\nfile" : "data"
		let targetFile = context.url.appending(path: targetPath)
		try FileManager.default.createDirectory(
			at: targetFile.deletingLastPathComponent(), withIntermediateDirectories: true)
		try Data("tracked target".utf8).write(to: targetFile)
		_ = try await run(["add", "--", targetPath], in: context)
		_ = try await run(["commit", "-m", "target file"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["rm", "--", targetPath], in: context)
		_ = try await run(["commit", "-m", "remove target file"], in: context)
		let privateFile: URL
		if kind == "child" {
			try FileManager.default.createDirectory(at: targetFile, withIntermediateDirectories: true)
			privateFile = targetFile.appending(path: "private.txt")
		} else if kind == "parent" {
			privateFile = context.url.appending(path: "folder")
		} else {
			privateFile = targetFile
		}
		try Data("private local work".utf8).write(to: privateFile)
		if kind == "ignored" {
			try Data("data\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		}
		let expected = try await resetContext(in: context)
		let index = try Data(contentsOf: context.url.appending(path: ".git/index"))

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.operations.requestReset(
				to: target, mode: .hard, expecting: expected, at: context.url)
		}

		#expect(try String(contentsOf: privateFile, encoding: .utf8) == "private local work")
		#expect(try Data(contentsOf: context.url.appending(path: ".git/index")) == index)
		let actual = try await resetContext(in: context)
		#expect(actual == expected)
		try await context.repository.changes.requestStage(path: "tracked.txt", at: context.url)
	}

	@Test(arguments: ["branch", "commit", "create", "tracking"])
	func everyCheckoutPathProtectsIgnoredLocalFiles(kind: String) async throws {
		let context = try await makeContext()
		let file = context.url.appending(path: "local.secret")
		try Data("tracked".utf8).write(to: file)
		_ = try await run(["add", "local.secret"], in: context)
		_ = try await run(["commit", "-m", "tracked target"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["branch", "target"], in: context)
		_ = try await run(["rm", "local.secret"], in: context)
		_ = try await run(["commit", "-m", "remove local secret"], in: context)
		_ = try await run(["remote", "add", "origin", "https://example.com/repo.git"], in: context)
		_ = try await run(["update-ref", "refs/remotes/origin/target", target], in: context)
		try Data("local.secret\n".utf8).write(to: context.url.appending(path: ".git/info/exclude"))
		try Data("private".utf8).write(to: file)
		let expected = try await resetContext(in: context)
		#expect(try await context.repository.content.requestWorkingTreeChanges(at: context.url).isEmpty)

		await #expect(throws: GitRepositoryError.self) {
			switch kind {
			case "branch":
				try await context.repository.references.requestSwitchBranch(
					named: "target", at: context.url)
			case "commit":
				try await context.repository.references.requestCheckoutCommit(target, at: context.url)
			case "create":
				try await context.repository.references.requestCreateBranch(
					named: "created", from: target, at: context.url)
			default:
				try await context.repository.references.requestCreateTrackingBranch(
					named: "created", tracking: "origin/target", at: context.url)
			}
		}

		#expect(try String(contentsOf: file, encoding: .utf8) == "private")
		let actual = try await resetContext(in: context)
		#expect(actual == expected)
		let branches = try await context.repository.content.requestBranches(at: context.url)
		#expect(!branches.contains { $0.name == "created" })
	}

	@Test
	func hardResetProtectsCaseInsensitivePathCollisions() async throws {
		let context = try await makeContext()
		let caseSensitive =
			try context.url.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey])
			.volumeSupportsCaseSensitiveNames == true
		guard !caseSensitive else { return }
		let tracked = context.url.appending(path: "Data")
		try Data("tracked".utf8).write(to: tracked)
		_ = try await run(["add", "Data"], in: context)
		_ = try await run(["commit", "-m", "target file"], in: context)
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["rm", "Data"], in: context)
		_ = try await run(["commit", "-m", "remove target file"], in: context)
		let untracked = context.url.appending(path: "data")
		try Data("private".utf8).write(to: untracked)
		let expected = try await resetContext(in: context)

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.operations.requestReset(
				to: target, mode: .hard, expecting: expected, at: context.url)
		}

		#expect(try String(contentsOf: untracked, encoding: .utf8) == "private")
		let actual = try await resetContext(in: context)
		#expect(actual == expected)
	}

	@Test
	func switchingADeletedLocalBranchDoesNotCreateATrackingBranch() async throws {
		let context = try await makeContext()
		let head = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["remote", "add", "origin", "https://example.com/repo.git"], in: context)
		_ = try await run(["update-ref", "refs/remotes/origin/feature", head], in: context)

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.references.requestSwitchBranch(named: "feature", at: context.url)
		}

		let branches = try await context.repository.content.requestBranches(at: context.url)
		#expect(!branches.contains { $0.name == "feature" })
	}

	@Test(arguments: ["branch", "head"])
	func resetRejectsAChangedConfirmationContext(change: String) async throws {
		let context = try await makeContext()
		let expected = try await resetContext(in: context)
		if change == "branch" {
			try await context.repository.references.requestCreateBranch(named: "other", at: context.url)
		} else {
			_ = try await run(["commit", "--allow-empty", "-m", "new head"], in: context)
		}
		let current = try await resetContext(in: context)

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.operations.requestReset(
				to: expected.headHash, mode: .hard, expecting: expected, at: context.url)
		}

		let actual = try await resetContext(in: context)
		#expect(actual == current)
	}

	@Test(arguments: GitResetMode.allCases)
	func aResetExcludesOtherWritersAcrossRepositoryInstances(mode: GitResetMode) async throws {
		let context = try await makeContext()
		let target = try await run(["rev-parse", "HEAD"], in: context)
		_ = try await run(["commit", "--allow-empty", "-m", "latest"], in: context)
		_ = try await run(["branch", "other"], in: context)
		let expected = try await resetContext(in: context)
		let marker = context.url.appending(path: ".git/reset-started")
		let release = context.url.appending(path: ".git/reset-release")
		let executable = context.url.appending(path: ".git/paused-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" reset "*|*" read-tree "*)
		    touch '\(marker.path)'
		    while [ ! -f '\(release.path)' ]; do /bin/sleep 0.01; done
		    ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let resetting = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(
					executableURL: executable, terminationGracePeriod: 0.01),
				credentialStore: GitCredentialPersistingStub()))
		let task = Task {
			try await resetting.operations.requestReset(
				to: target, mode: mode, expecting: expected, at: context.url)
		}
		defer {
			try? Data().write(to: release)
			task.cancel()
		}
		try await waitForFile(marker)

		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.references.requestSwitchBranch(named: "other", at: context.url)
		}
		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.changes.requestStage(path: "tracked.txt", at: context.url)
		}
		let alias = context.url.appending(path: ".git/repository-alias")
		try FileManager.default.createSymbolicLink(at: alias, withDestinationURL: context.url)
		await #expect(throws: GitRepositoryError.self) {
			try await context.repository.references.requestSwitchBranch(named: "other", at: alias)
		}
		let independent = try await makeContext()
		try await independent.repository.references.requestCreateBranch(
			named: "independent", at: independent.url)
		try Data().write(to: release)
		try await task.value

		let actual = try await resetContext(in: context)
		let other = try await run(["rev-parse", "refs/heads/other"], in: context)
		#expect(actual.headHash == target)
		#expect(actual.branchName == expected.branchName)
		#expect(other == expected.headHash)
		try await context.repository.references.requestSwitchBranch(named: "other", at: context.url)
	}

	@Test
	func cancellationReleasesTheRepositoryForTheNextCheckout() async throws {
		let context = try await makeContext()
		let expected = try await resetContext(in: context)
		_ = try await run(["branch", "other"], in: context)
		let marker = context.url.appending(path: ".git/reset-started")
		let executable = context.url.appending(path: ".git/cancellable-git")
		try """
		#!/bin/sh
		case " $* " in
		  *" reset "*)
		    touch '\(marker.path)'
		    exec /bin/sleep 30
		    ;;
		esac
		exec /usr/bin/git "$@"
		""".write(to: executable, atomically: true, encoding: .utf8)
		try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
		let resetting = GitRepositoryFixture(
			runner: GitProcessRunner(
				configuration: GitProcessConfiguration(
					executableURL: executable, terminationGracePeriod: 0.01),
				credentialStore: GitCredentialPersistingStub()))
		let task = Task {
			try await resetting.operations.requestReset(
				to: expected.headHash, mode: .soft, expecting: expected, at: context.url)
		}
		defer { task.cancel() }
		try await waitForFile(marker)

		task.cancel()
		await #expect(throws: CancellationError.self) { try await task.value }
		try await context.repository.references.requestSwitchBranch(named: "other", at: context.url)

		let actual = try await resetContext(in: context)
		#expect(actual.branchName == "other")
		#expect(actual.headHash == expected.headHash)
	}

	private func makeContext() async throws -> Context {
		let url = FileManager.default.temporaryDirectory.appending(
			path: "PluminonCheckoutReset-\(UUID().uuidString)")
		try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
		let identity = url.appending(path: ".git/app.config")
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(globalConfigurationURL: identity),
			credentialStore: GitCredentialPersistingStub())
		let context = Context(url: url, runner: runner)
		_ = try await run(["init", "--quiet"], in: context)
		try GitIdentityConfiguration(name: "Review", email: "review@example.com").save(to: identity)
		try Data("base".utf8).write(to: url.appending(path: "tracked.txt"))
		_ = try await run(["add", "tracked.txt"], in: context)
		_ = try await run(["commit", "-m", "initial"], in: context)
		return context
	}

	private func resetContext(in context: Context) async throws -> GitResetContext {
		let branch = try #require(
			try await context.repository.content.requestBranches(at: context.url).first(
				where: \.isCurrent))
		return GitResetContext(branchName: branch.name, headHash: branch.hash)
	}

	private func run(_ arguments: [String], in context: Context) async throws -> String {
		try await context.runner.requestRun(arguments: arguments, at: context.url).standardOutput
			.trimmingCharacters(in: .newlines)
	}

	private func waitForFile(_ url: URL) async throws {
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: .seconds(5))
		while !FileManager.default.fileExists(atPath: url.path) {
			guard clock.now < deadline else {
				Issue.record("Timed out waiting for the reset command")
				throw CancellationError()
			}
			try await Task.sleep(for: .milliseconds(5))
		}
	}
}
