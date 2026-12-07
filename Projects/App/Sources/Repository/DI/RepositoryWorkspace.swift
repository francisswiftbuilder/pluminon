import CoreRepositoryDiffInterface
import FeatureRepositoryChanges
import FeatureRepositoryChangesDiff
import FeatureRepositoryCommit
import FeatureRepositoryCommitPlanning
import FeatureRepositoryConflicts
import FeatureRepositoryHistory
import FeatureRepositoryOperations
import FeatureRepositoryReferences
import FeatureRepositoryRemotes
import FeatureRepositoryStashes
import FeatureRepositorySync
import FeatureRepositoryTree

@MainActor
final class RepositoryWorkspace {
	let viewModel: WorkspaceViewModel
	let changesViewModel: ChangesViewModel
	let changesDiffViewModel: ChangesDiffViewModel
	let commitViewModel: CommitViewModel
	let planningViewModel: CommitPlanViewModel?
	let conflictViewModel: ConflictViewModel
	let historyViewModel: HistoryViewModel
	let operationViewModel: RepositoryOperationViewModel
	let referencesViewModel: RepositoryReferencesViewModel
	let syncViewModel: RepositorySyncViewModel
	let remotesViewModel: RemotesViewModel
	let stashesViewModel: StashesViewModel
	let treeViewModel: RepositoryTreeViewModel
	let diffPreferences: WorkspaceDiffPreferences
	let changesDiffSearchState: RepositoryDiffSearchState
	let historyDiffSearchState: RepositoryDiffSearchState
	let stashesDiffSearchState: RepositoryDiffSearchState
	let commitActions: RepositoryCommitActions
	let focusedActionsViewModel: RepositoryFocusedActionsViewModel

	init(
		viewModel: WorkspaceViewModel,
		changesViewModel: ChangesViewModel,
		changesDiffViewModel: ChangesDiffViewModel,
		commitViewModel: CommitViewModel,
		planningViewModel: CommitPlanViewModel?,
		conflictViewModel: ConflictViewModel,
		historyViewModel: HistoryViewModel,
		operationViewModel: RepositoryOperationViewModel,
		referencesViewModel: RepositoryReferencesViewModel,
		syncViewModel: RepositorySyncViewModel,
		remotesViewModel: RemotesViewModel,
		stashesViewModel: StashesViewModel,
		treeViewModel: RepositoryTreeViewModel,
		diffPreferences: WorkspaceDiffPreferences,
		changesDiffSearchState: RepositoryDiffSearchState,
		historyDiffSearchState: RepositoryDiffSearchState,
		stashesDiffSearchState: RepositoryDiffSearchState,
		commitActions: RepositoryCommitActions,
		focusedActionsViewModel: RepositoryFocusedActionsViewModel
	) {
		self.viewModel = viewModel
		self.changesViewModel = changesViewModel
		self.changesDiffViewModel = changesDiffViewModel
		self.commitViewModel = commitViewModel
		self.planningViewModel = planningViewModel
		self.conflictViewModel = conflictViewModel
		self.historyViewModel = historyViewModel
		self.operationViewModel = operationViewModel
		self.referencesViewModel = referencesViewModel
		self.syncViewModel = syncViewModel
		self.remotesViewModel = remotesViewModel
		self.stashesViewModel = stashesViewModel
		self.treeViewModel = treeViewModel
		self.diffPreferences = diffPreferences
		self.changesDiffSearchState = changesDiffSearchState
		self.historyDiffSearchState = historyDiffSearchState
		self.stashesDiffSearchState = stashesDiffSearchState
		self.commitActions = commitActions
		self.focusedActionsViewModel = focusedActionsViewModel
	}

	func onAppear() {
		viewModel.didFetchRemoteState()
		changesDiffViewModel.onAppear()
		conflictViewModel.onAppear()
		historyViewModel.onAppear()
		stashesViewModel.onAppear()
		treeViewModel.onAppear()
		changesDiffSearchState.model.onAppear()
		historyDiffSearchState.model.onAppear()
		stashesDiffSearchState.model.onAppear()
	}

	func onDisappear() {
		changesViewModel.onDisappear()
		changesDiffViewModel.onDisappear()
		commitViewModel.onDisappear()
		conflictViewModel.onDisappear()
		historyViewModel.onDisappear()
		operationViewModel.onDisappear()
		referencesViewModel.onDisappear()
		syncViewModel.onDisappear()
		remotesViewModel.onDisappear()
		stashesViewModel.onDisappear()
		treeViewModel.onDisappear()
		changesDiffSearchState.model.onDisappear()
		historyDiffSearchState.model.onDisappear()
		stashesDiffSearchState.model.onDisappear()
	}
}
