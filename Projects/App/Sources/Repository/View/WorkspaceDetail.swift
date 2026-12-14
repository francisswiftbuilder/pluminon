import CoreRepositoryDiffInterface
import CoreRepositoryUI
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
import SwiftUI

struct WorkspaceDetail: View {
	@Bindable var viewModel: WorkspaceViewModel
	private let operationViewModel: RepositoryOperationViewModel
	private let referencesViewModel: RepositoryReferencesViewModel
	let syncViewModel: RepositorySyncViewModel
	let remotesViewModel: RemotesViewModel
	let changesViewModel: ChangesViewModel
	let changesDiffViewModel: ChangesDiffViewModel
	let commitViewModel: CommitViewModel
	let planningViewModel: CommitPlanViewModel?
	let conflictViewModel: ConflictViewModel
	let historyViewModel: HistoryViewModel
	let stashesViewModel: StashesViewModel
	let treeViewModel: RepositoryTreeViewModel
	let diffPreferences: WorkspaceDiffPreferences
	let changesDiffSearchState: any DiffSearchState
	let historyDiffSearchState: any DiffSearchState
	let stashesDiffSearchState: any DiffSearchState
	let commitActions: RepositoryCommitActions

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
		changesDiffSearchState: any DiffSearchState,
		historyDiffSearchState: any DiffSearchState,
		stashesDiffSearchState: any DiffSearchState,
		commitActions: RepositoryCommitActions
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
	}

	var body: some View {
		let selectedSection = viewModel.navigation.selectedSection
		Group {
			if viewModel.repositoryURL == nil {
				EmptyStateView(
					title: "Open a Git Repository",
					systemImage: "externaldrive.badge.plus"
				)
			} else if viewModel.isLoadingContent {
				LoadingStateView(title: "Loading Repository")
			} else if let error = viewModel.initialLoadError {
				ContentUnavailableView {
					Label("Couldn’t Open Repository", systemImage: "folder.badge.exclamationmark")
				} description: {
					Text(error).textSelection(.enabled)
				} actions: {
					Button("Try Again", action: viewModel.didRequestRefresh)
						.buttonStyle(.borderedProminent)
				}
			} else {
				switch selectedSection {
				case .changes:
					ChangesView(
						diffSearchState: changesDiffSearchState,
						viewModel: changesViewModel,
						diffViewModel: changesDiffViewModel,
						commitViewModel: commitViewModel,
						planningViewModel: planningViewModel,
						conflictViewModel: conflictViewModel,
						diffPreferences: diffPreferences,
						repositoryName: viewModel.repositoryName,
						currentBranchStatus: referencesViewModel.currentBranchStatus,
						repositoryURL: viewModel.repositoryURL,
						saveStash: { viewModel.navigation.selectSidebarItem(.section(.stashes)) },
						onDiffOptionsChanged: viewModel.didChangeDiffOptions
					)
				case .history, .branches:
					RepositoryHistoryDetailView(
						diffSearchState: historyDiffSearchState,
						historyViewModel: historyViewModel,
						operationViewModel: operationViewModel,
						referencesViewModel: referencesViewModel,
						syncViewModel: syncViewModel,
						remotesViewModel: remotesViewModel,
						diffPreferences: diffPreferences,
						repositoryName: viewModel.repositoryName,
						commitActions: commitActions,
						onDiffOptionsChanged: viewModel.didChangeDiffOptions
					)
				case .remotes:
					RemotesView(
						viewModel: remotesViewModel,
						isRepositoryMutating: operationViewModel.isLoading || referencesViewModel.isLoading
					) { preferredRemoteName in
						RemoteActionBar(syncViewModel: syncViewModel, preferredRemoteName: preferredRemoteName)
					}
				case .stashes:
					StashesView(
						diffSearchViewModel: stashesDiffSearchState,
						stashesViewModel: stashesViewModel,
						diffPreferences: diffPreferences,
						onDiffOptionsChanged: viewModel.didChangeDiffOptions
					)
				case .tree:
					RepositoryTreeView(viewModel: treeViewModel)
				}
			}
		}
		.safeAreaInset(edge: .top, spacing: 0) {
			VStack(spacing: 0) {
				if let warning = commitViewModel.refreshWarning {
					HStack {
						Label(warning, systemImage: "exclamationmark.triangle")
							.font(.callout)
							.textSelection(.enabled)
						Spacer()
						Button("Retry Refresh", action: viewModel.didRequestRefresh)
							.disabled(viewModel.isLoading)
					}
					.padding(10)
					.background(.bar)
				}
				if selectedSection == .history || selectedSection == .branches,
					!viewModel.historyWarnings.isEmpty
				{
					Label("Some history or tags could not be loaded", systemImage: "exclamationmark.triangle")
						.font(.caption)
						.frame(maxWidth: .infinity, alignment: .leading)
						.padding(8)
						.background(.bar)
						.help(viewModel.historyWarnings.joined(separator: "\n\n"))
						.accessibilityHint(viewModel.historyWarnings.joined(separator: "\n"))
				}
				if operationViewModel.operationState.isDetached {
					RepositoryDetachedHeadBanner(
						viewModel: referencesViewModel
					)
				}
				if operationViewModel.operationState.operation != nil
					|| operationViewModel.operationState.hasConflicts
				{
					RepositoryOperationBanner(
						viewModel: operationViewModel
					)
				}
			}
		}
		.modifier(RepositoryErrorAlertModifier(message: $viewModel.alertMessage))
	}
}
