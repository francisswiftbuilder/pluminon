import Foundation
import Testing

@testable import CoreGitExecution

struct GitRemoteParsingTests {
	@Test
	func readsConfiguredURLsWithoutInventingAnInheritedPushURL() throws {
		let output =
			"remote.origin.url\nhttps://example.com/repo.git\0remote.origin.fetch\n+refs/heads/*:refs/remotes/origin/*\0"
		let remote = try #require(GitOutputParser.parseRemotes(output).first)
		#expect(remote.fetchURL == "https://example.com/repo.git")
		#expect(remote.pushURL == nil)
		#expect(remote.pushURLs.isEmpty)
	}

	@Test
	func preservesMultipleURLsAndRemoteNamesContainingDotsOrSlashes() throws {
		let output =
			"remote.team/origin.example.url\nfirst\0remote.team/origin.example.url\nsecond\0remote.team/origin.example.pushurl\npush-one\0remote.team/origin.example.pushurl\npush-two\0remote.pushdefault\norigin\0"
		let remotes = GitOutputParser.parseRemotes(output)
		let remote = try #require(remotes.first)
		#expect(remotes.count == 1)
		#expect(remote.name == "team/origin.example")
		#expect(remote.fetchURLs == ["first", "second"])
		#expect(remote.pushURLs == ["push-one", "push-two"])
		#expect(remote.hasMultipleURLs)
	}

	@Test
	func parsesFullyQualifiedTrackingRefsAndSkipsSymbolicHEAD() {
		let output = """
			refs/remotes/origin/main\t1234567\t1234567890abcdef\t
			refs/remotes/origin/feature/sidebar\t2345678\t234567890abcdef1\t
			refs/remotes/origin/HEAD\t1234567\t1234567890abcdef\trefs/remotes/origin/main
			"""
		let branches = GitOutputParser.parseRemoteBranches(output, remoteNames: ["origin"])
		#expect(branches.map(\.name) == ["main", "feature/sidebar"])
		#expect(branches.map(\.remoteName) == ["origin", "origin"])
		#expect(branches.first?.fullName == "origin/main")
	}

	@Test
	func matchesTheCompleteRemoteNameBeforeSplittingTheBranch() throws {
		let output = "refs/remotes/team/origin/feature/main\tabcdef0\tabcdef0123456789\t"
		let branch = try #require(
			GitOutputParser.parseRemoteBranches(output, remoteNames: ["team", "team/origin"]).first)
		#expect(branch.remoteName == "team/origin")
		#expect(branch.name == "feature/main")
		#expect(branch.fullName == "team/origin/feature/main")
	}
}

extension GitRemoteParsingTests {
	@Test
	func selectedInsertionsUseTheIndexPositionInBothDirections() throws {
		let forward = "--- a/file\n+++ b/file\n@@ -1,2 +1,4 @@\n+first\n one\n+second\n two\n"
		let patch = try GitLinePatchBuilder.makePatch(
			from: forward, selection: .init(oldLineNumber: nil, newLineNumber: 3))
		#expect(patch.hasSuffix("@@ -1,0 +2,1 @@\n+second\n"))

		let reverse = "--- a/file\n+++ b/file\n@@ -1,4 +1,2 @@\n-first\n one\n-second\n two\n"
		let restored = try GitLinePatchBuilder.makePatch(
			from: reverse, selection: .init(oldLineNumber: 3, newLineNumber: nil), action: .unstage)
		#expect(restored.hasSuffix("@@ -2,1 +1,0 @@\n-second\n"))
	}

	@Test
	func aRebasedPatchKeepsCarriageReturnsAndMissingFinalNewlines() throws {
		let diff =
			"--- a/f\n+++ b/f\n@@ -0,0 +1 @@\n+skip\r\n@@ -3 +4 @@\n-old\r\n+new\n\\ No newline at end of file\n"
		let units = try GitCommitUnitParser.parse(diff, path: "f")
		let patch = try GitCommitUnitParser.combinedPatch(for: Array(units.suffix(1)))
		#expect(
			patch == "--- a/f\n+++ b/f\n@@ -3 +3,1 @@\n-old\r\n+new\n\\ No newline at end of file\n")
	}

	@Test
	func combinedPatchRebasesOnlyTheSelectedHunks() throws {
		let diff =
			"--- a/file\n+++ b/file\n@@ -0,0 +1 @@\n+skip\n@@ -2,0 +4 @@\n+x\n@@ -5,0 +8 @@\n+y\n"
		let units = try GitCommitUnitParser.parse(diff, path: "file")
		let patch = try GitCommitUnitParser.combinedPatch(for: Array(units.dropFirst().reversed()))
		#expect(patch == "--- a/file\n+++ b/file\n@@ -2,0 +3,1 @@\n+x\n@@ -5,0 +7,1 @@\n+y\n")
	}

	@Test
	func selectedInsertionAppliesToTheRightFileWithCustomDiffSettings() throws {
		let manager = FileManager.default
		let root = manager.temporaryDirectory.appending(
			path: UUID().uuidString, directoryHint: .isDirectory)
		let folder = root.appending(path: "nested", directoryHint: .isDirectory)
		try manager.createDirectory(at: folder, withIntermediateDirectories: true)
		defer {
			do { try manager.removeItem(at: root) } catch { Issue.record(error) }
		}
		func git(_ arguments: [String]) throws -> String {
			let process = Process()
			let output = Pipe()
			process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
			process.arguments = arguments
			process.currentDirectoryURL = root
			process.standardOutput = output
			process.environment = ["HOME": root.path, "GIT_CONFIG_NOSYSTEM": "1"]
			try process.run()
			let data = output.fileHandleForReading.readDataToEndOfFile()
			process.waitUntilExit()
			try #require(process.terminationStatus == 0)
			return String(decoding: data, as: UTF8.self)
		}
		_ = try git(["init", "-q"])
		let file = folder.appending(path: "a")
		let original = "one\ntwo\nthree\n"
		try Data(original.utf8).write(to: file)
		try Data(original.utf8).write(to: root.appending(path: "a"))
		_ = try git(["add", "a", "nested/a"])
		try Data("first\none\ntwo\nsecond\nthree\n".utf8).write(to: file)
		let diff = try git(["-c", "diff.noprefix=true", "diff", "--default-prefix", "--unified=0"])
		let units = try GitCommitUnitParser.parse(diff, path: "nested/a")
		let combined = try GitCommitUnitParser.combinedPatch(for: Array(units.suffix(1)))
		let patch = try GitLinePatchBuilder.makePatch(
			from: diff, selection: .init(oldLineNumber: nil, newLineNumber: 4))
		let hunk = try GitHunkPatchBuilder.makePatch(
			from: diff, selection: .init(oldStartLine: 2, newStartLine: 4), action: .stage)
		for selected in [combined, patch, hunk] {
			try Data(selected.utf8).write(to: root.appending(path: "selection.patch"))
			_ = try git(["apply", "--cached", "--unidiff-zero", "selection.patch"])
			#expect(try git(["show", ":nested/a"]) == "one\ntwo\nsecond\nthree\n")
			#expect(try git(["show", ":a"]) == original)
			_ = try git(["apply", "--cached", "--reverse", "--unidiff-zero", "selection.patch"])
			#expect(try git(["show", ":nested/a"]) == original)
		}
	}

	@Test(arguments: [false, true])
	func rollbackRestoresOnlyUntouchedReplacements(concurrentEdit: Bool) throws {
		let manager = FileManager.default
		let root = manager.temporaryDirectory.resolvingSymlinksInPath().appending(
			path: UUID().uuidString, directoryHint: .isDirectory)
		try manager.createDirectory(at: root, withIntermediateDirectories: false)
		defer {
			do { try manager.removeItem(at: root) } catch { Issue.record(error) }
		}
		let transaction = try GitDiscardTransaction(repositoryURL: root, gitDirectory: root)
		let file = root.appending(path: "a")
		try Data("original".utf8).write(to: file)
		try transaction.capture(path: "a")
		try manager.createDirectory(
			at: transaction.replacementsURL.appending(path: "dir"),
			withIntermediateDirectories: true)
		for path in ["a", "dir/added"] {
			try Data("replacement".utf8).write(to: transaction.replacementsURL.appending(path: path))
			try transaction.installReplacement(for: path)
		}
		if concurrentEdit { try Data("user edit".utf8).write(to: file) }
		#expect(transaction.rollback() == !concurrentEdit)
		#expect(!manager.fileExists(atPath: root.appending(path: "dir").path))
		#expect(try Data(contentsOf: file) == Data((concurrentEdit ? "user edit" : "original").utf8))
		if concurrentEdit {
			#expect(
				try Data(contentsOf: transaction.originalsURL.appending(path: "a")) == Data("original".utf8)
			)
		}
	}
}
