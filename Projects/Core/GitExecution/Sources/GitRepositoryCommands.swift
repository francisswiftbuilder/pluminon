import CoreGitExecutionInterface
import Foundation

public struct GitRepositoryCommands: Sendable {
	public static let maximumPreviewByteCount = 10 * 1_024 * 1_024
	public let runner: any GitCommandRunning
	public let worktree: GitWorktreeMetadata
	public let untrackedFileProtection: GitUntrackedFileProtection
	public let archiveDiscardedFiles: @Sendable (URL) throws -> Void

	public init(
		runner: any GitCommandRunning,
		archiveDiscardedFiles: @escaping @Sendable (URL) throws -> Void = {
			try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
		}
	) {
		self.runner = runner
		worktree = GitWorktreeMetadata(runner: runner)
		untrackedFileProtection = GitUntrackedFileProtection(runner: runner, worktree: worktree)
		self.archiveDiscardedFiles = archiveDiscardedFiles
	}
}
