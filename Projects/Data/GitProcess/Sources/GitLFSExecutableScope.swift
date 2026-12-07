import Foundation

final class GitLFSExecutableScope: Sendable {
	static let executableEnvironmentKey = "PLUMINON_GIT_LFS_EXECUTABLE"
	static let installationURLs = [
		URL(filePath: "/opt/homebrew/bin/git-lfs"),
		URL(filePath: "/usr/local/bin/git-lfs"),
	]

	let directoryURL: URL
	let configurationURL: URL
	let executableURL: URL
	let hasExecutable: Bool

	init(executableURLs: [URL]) throws {
		let fileManager = FileManager.default
		let installedExecutable = executableURLs.first { url in
			guard fileManager.isExecutableFile(atPath: url.path) else { return false }
			let resourceValues = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [
				.isRegularFileKey
			])
			return resourceValues?.isRegularFile == true
		}
		let directoryURL = fileManager.temporaryDirectory
			.appending(path: "PluminonGitLFS-\(UUID().uuidString)", directoryHint: .isDirectory)
		let configurationURL = directoryURL.appending(path: "config")
		let executableURL = directoryURL.appending(path: "git-lfs")
		try fileManager.createDirectory(
			at: directoryURL, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
		do {
			// Keep the filter on the same executable used to decide whether to broker LFS downloads.
			try #"""
			[filter "lfs"]
				process = "\"$\#(Self.executableEnvironmentKey)\" filter-process"
				clean = "\"$\#(Self.executableEnvironmentKey)\" clean -- %f"
				smudge = "\"$\#(Self.executableEnvironmentKey)\" smudge -- %f"
				required = true

			"""#.write(to: configurationURL, atomically: true, encoding: .utf8)
			if let installedExecutable {
				try fileManager.createSymbolicLink(
					at: executableURL, withDestinationURL: installedExecutable)
			}
		} catch {
			try? fileManager.removeItem(at: directoryURL)
			throw error
		}
		self.directoryURL = directoryURL
		self.configurationURL = configurationURL
		self.executableURL = executableURL
		hasExecutable = installedExecutable != nil
	}

	deinit {
		try? FileManager.default.removeItem(at: directoryURL)
	}
}
