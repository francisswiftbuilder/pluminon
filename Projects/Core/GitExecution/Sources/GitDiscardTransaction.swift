import Darwin
import Foundation
import SharedGitErrorInterface

public final class GitDiscardTransaction {
	public let originalsURL: URL
	public let replacementsURL: URL

	private let directoryURL: URL
	private let repositoryURL: URL
	private var capturedPaths: [String] = []
	private var installed: [(path: String, attributes: stat)] = []
	private var createdDirectories: [URL] = []
	private var keepReplacements = false

	public init(repositoryURL: URL, gitDirectory: URL) throws {
		self.repositoryURL = repositoryURL
		let identifier = UUID().uuidString
		directoryURL = gitDirectory.appending(
			path: "pluminon-discard-\(identifier)", directoryHint: .isDirectory)
		originalsURL = directoryURL.appending(
			path: "Pluminon Discard \(identifier)", directoryHint: .isDirectory)
		replacementsURL = directoryURL.appending(path: "restore", directoryHint: .isDirectory)
		try FileManager.default.createDirectory(
			at: directoryURL, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
	}

	deinit {
		guard !keepReplacements else { return }
		let disposableURL = capturedPaths.isEmpty ? directoryURL : replacementsURL
		try? FileManager.default.removeItem(at: disposableURL)
	}

	public func capture(path: String) throws {
		let source = try workingTreeURL(for: path)
		let destination = originalsURL.appending(path: path)
		try prepareDirectory(for: destination)
		do {
			try moveExclusively(from: source, to: destination)
			capturedPaths.append(path)
		} catch let error as POSIXError where error.code == .ENOENT {
			return
		}
	}

	public func removeEmptyDirectory(at path: String) throws {
		let destination = try workingTreeURL(for: path)
		_ = rmdir(destination.path)
	}

	public func validateReplacementDestination(for path: String) throws {
		let destination = try workingTreeURL(for: path)
		var attributes = stat()
		if lstat(destination.path, &attributes) == 0 { throw replacementCollision(at: path) }
		if errno != ENOENT { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
	}

	public func installReplacement(for path: String) throws {
		let destination = try workingTreeURL(for: path)
		let source = replacementsURL.appending(path: path)
		let attributes = try fileAttributes(at: source)
		var parent = destination.deletingLastPathComponent()
		var missing: [URL] = []
		while parent.path != repositoryURL.path && !FileManager.default.fileExists(atPath: parent.path)
		{
			missing.append(parent)
			parent = parent.deletingLastPathComponent()
		}
		for directory in missing.reversed() {
			try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
			createdDirectories.append(directory)
		}
		do {
			try moveExclusively(from: source, to: destination)
			installed.append((path, attributes))
		} catch let error as POSIXError where error.code == .EEXIST {
			throw replacementCollision(at: path)
		}
	}

	public func rollback() -> Bool {
		var restored = true
		for (path, original) in installed.reversed() {
			do {
				let destination = try workingTreeURL(for: path)
				let backup = replacementsURL.appending(path: path)
				guard matches(try fileAttributes(at: destination), original) else {
					restored = false
					continue
				}
				try moveExclusively(from: destination, to: backup)
				keepReplacements = true
				guard matches(try fileAttributes(at: backup), original) else {
					try moveExclusively(from: backup, to: destination)
					keepReplacements = false
					restored = false
					continue
				}
				keepReplacements = false
			} catch {
				restored = false
				if keepReplacements { break }
			}
		}
		for directory in createdDirectories.reversed() {
			if rmdir(directory.path) != 0 && errno != ENOENT { restored = false }
		}
		capturedPaths = capturedPaths.reversed().filter { path in
			do {
				let destination = try workingTreeURL(for: path)
				try prepareDirectory(for: destination)
				try moveExclusively(from: originalsURL.appending(path: path), to: destination)
				return false
			} catch {
				return true
			}
		}
		return restored && capturedPaths.isEmpty
	}

	private func fileAttributes(at url: URL) throws -> stat {
		var attributes = stat()
		guard lstat(url.path, &attributes) == 0 else {
			throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
		}
		return attributes
	}

	private func matches(_ file: stat, _ installed: stat) -> Bool {
		file.st_dev == installed.st_dev && file.st_ino == installed.st_ino
			&& file.st_size == installed.st_size && file.st_mode == installed.st_mode
			&& file.st_mtimespec.tv_sec == installed.st_mtimespec.tv_sec
			&& file.st_mtimespec.tv_nsec == installed.st_mtimespec.tv_nsec
	}

	public func archiveOriginals(using archive: (URL) throws -> Void) throws {
		guard !capturedPaths.isEmpty else { return }
		try archive(originalsURL)
		capturedPaths = []
	}

	private func replacementCollision(at path: String) -> GitRepositoryError {
		.commandFailed(
			"A new file appeared at \(path) while replacing working files. That file was kept.")
	}

	private func workingTreeURL(for path: String) throws -> URL {
		let url = repositoryURL.appending(path: path).standardizedFileURL
		let parent = url.deletingLastPathComponent()
		guard url.path.hasPrefix(repositoryURL.path + "/"),
			parent.path == parent.resolvingSymlinksInPath().path
		else { throw GitRepositoryError.invalidFilePath }
		return url
	}

	private func prepareDirectory(for url: URL) throws {
		try FileManager.default.createDirectory(
			at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
	}

	private func moveExclusively(from source: URL, to destination: URL) throws {
		guard renamex_np(source.path, destination.path, UInt32(RENAME_EXCL)) == 0 else {
			throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
		}
	}
}
