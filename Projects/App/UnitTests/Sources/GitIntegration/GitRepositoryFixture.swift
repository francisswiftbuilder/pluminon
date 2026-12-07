import DataGitProcessInterface
import Foundation

@testable import DataGitProcess
@testable import DataRepositoryChanges
@testable import DataRepositoryCommit
@testable import DataRepositoryCommitPlanning
@testable import DataRepositoryConflicts
@testable import DataRepositoryContent
@testable import DataRepositoryDiff
@testable import DataRepositoryHistory
@testable import DataRepositoryOpening
@testable import DataRepositoryOperations
@testable import DataRepositoryReferences
@testable import DataRepositoryRemotes
@testable import DataRepositoryStashes
@testable import DataRepositorySync
@testable import DataRepositoryTree
@testable import DomainRepositoryContent

struct GitRepositoryFixture {
	let changes: LocalGitChangesRepository
	let commit: LocalGitCommitRepository
	let commitPlanning: LocalGitCommitPlanningRepository
	let conflicts: LocalGitConflictsRepository
	let content: LocalGitContentRepository
	let diff: LocalGitDiffRepository
	let history: LocalGitHistoryRepository
	let opening: LocalGitOpeningRepository
	let operations: LocalGitOperationsRepository
	let references: LocalGitReferencesRepository
	let remotes: LocalGitRemotesRepository
	let stashes: LocalGitStashesRepository
	let sync: LocalGitSyncRepository
	let tree: LocalGitTreeRepository

	var contentUseCase: DefaultRepositoryContentUseCase {
		DefaultRepositoryContentUseCase(
			repository: content, readHistory: history.requestCommitHistory, readTree: tree.requestFileTree
		)
	}

	init(configuration: GitProcessConfiguration = GitProcessConfiguration()) {
		self.init(runner: GitProcessRunner(configuration: configuration))
	}

	init(
		runner: GitProcessRunner,
		archiveDiscardedFiles: @escaping @Sendable (URL) throws -> Void = {
			try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
		}
	) {
		sync = LocalGitSyncRepository(runner: runner)
		changes = LocalGitChangesRepository(
			runner: runner, archiveDiscardedFiles: archiveDiscardedFiles)
		commit = LocalGitCommitRepository(runner: runner)
		commitPlanning = LocalGitCommitPlanningRepository(runner: runner)
		conflicts = LocalGitConflictsRepository(
			runner: runner, archiveDiscardedFiles: archiveDiscardedFiles)
		content = LocalGitContentRepository(runner: runner)
		diff = LocalGitDiffRepository(runner: runner)
		history = LocalGitHistoryRepository(runner: runner)
		opening = LocalGitOpeningRepository(runner: runner)
		operations = LocalGitOperationsRepository(
			runner: runner, archiveDiscardedFiles: archiveDiscardedFiles)
		references = LocalGitReferencesRepository(
			runner: runner, fetchRemote: sync.requestFetch(remote:at:allowsUserInteraction:))
		remotes = LocalGitRemotesRepository(runner: runner)
		stashes = LocalGitStashesRepository(runner: runner)
		tree = LocalGitTreeRepository(runner: runner)
	}
}
