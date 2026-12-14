import CoreRepositoryDiffInterface
import CoreRepositorySearch
import FeatureRepositoryChanges
import FeatureRepositoryChangesDiff
import FeatureRepositoryCommit
import FeatureRepositoryCommitInterface
import FeatureRepositoryCommitPlanning
import FeatureRepositoryConflicts
import FeatureRepositoryHistory
import FeatureRepositoryOperations
import FeatureRepositoryReferences
import FeatureRepositoryRemotes
import FeatureRepositoryStashes
import FeatureRepositorySync
import FeatureRepositoryTree
import FeatureSettingsInterface
import Foundation

@MainActor
final class RepositoryWorkspaceAssembly {
	private let dependencies: RepositoryWorkspaceAssemblyDependencies

	init(dependencies: RepositoryWorkspaceAssemblyDependencies) {
		self.dependencies = dependencies
	}

	func makeWorkspace(repositoryURL: URL?) -> RepositoryWorkspace {
		let diffPreferences = WorkspaceDiffPreferences()
		let changesDiffSearchState = RepositoryDiffSearchState(model: RepositorySearchViewModel())
		let historyDiffSearchState = RepositoryDiffSearchState(model: RepositorySearchViewModel())
		let stashesDiffSearchState = RepositoryDiffSearchState(model: RepositorySearchViewModel())
		let output = RepositoryWorkspaceOutput()
		let openExternalEditor: (@MainActor (URL, String?) throws -> Void)?
		if let opener = dependencies.externalEditorOpener {
			openExternalEditor = { fileURL, applicationBundleIdentifier in
				try opener.openFile(
					at: fileURL,
					applicationBundleIdentifier: applicationBundleIdentifier
				)
			}
		} else {
			openExternalEditor = nil
		}
		let changesViewModel = ChangesViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				changesUseCase: dependencies.changesUseCase,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError,
				didSelectConflict: { conflict in
					output.conflictViewModel?.didSelectConflict(conflict)
				},
				didSelectDiff: { selection, forceReload in
					output.changesDiffViewModel?.didSelect(selection, forceReload: forceReload)
				}
			)
		)
		let changesDiffViewModel = ChangesDiffViewModel(
			dependencies: .init(
				changesUseCase: dependencies.diffUseCase,
				preferences: diffPreferences,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didApplyMutation: { refreshedChanges, originalChange, source in
					output.changesViewModel?.didApplyDiffMutation(
						refreshedChanges,
						replacing: originalChange,
						source: source
					)
					output.stashesViewModel?.didChangeWorkingTreeState(
						hasChanges: output.changesViewModel?.changes.isEmpty == false
					)
					await output.workspaceViewModel?.didApplyDiffMutation()
				},
				didReceiveError: output.didReceiveError
			)
		)
		output.changesViewModel = changesViewModel
		output.changesDiffViewModel = changesDiffViewModel
		let conflictViewModel = ConflictViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				operationsUseCase: dependencies.conflictsUseCase,
				openExternalEditor: openExternalEditor,
				repositoryURL: { output.repositoryURL },
				externalEditorBundleIdentifier: {
					UserDefaults.standard.string(forKey: ExternalEditorPreferenceKey.bundleIdentifier)
				}
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError
			)
		)
		output.conflictViewModel = conflictViewModel
		let operationViewModel = RepositoryOperationViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				referencesUseCase: dependencies.operationsUseCase,
				operationsUseCase: dependencies.operationsUseCase,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError,
				didRequestViewConflicts: { conflict in
					output.navigation?.showConflict(conflict)
				}
			)
		)
		let referencesViewModel = RepositoryReferencesViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				referencesUseCase: dependencies.referencesUseCase,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError
			)
		)
		let syncViewModel = RepositorySyncViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				referencesUseCase: dependencies.syncUseCase,
				repositoryURL: { output.repositoryURL },
				canAutomaticallyFetch: { output.workspaceViewModel?.canAutomaticallyRefresh == true }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError,
				didFetchAutomatically: {
					output.workspaceViewModel?.didFetchRemoteState()
				}
			)
		)
		let remotesViewModel = RemotesViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				referencesUseCase: dependencies.remotesUseCase,
				branchDeletionUseCase: dependencies.referencesUseCase,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError
			)
		)
		let planningViewModel = dependencies.commitPlanningUseCase.map { useCase in
			CommitPlanViewModel(
				dependencies: .init(
					useCase: useCase, contentUseCase: dependencies.contentUseCase,
					repositoryURL: { output.repositoryURL }
				),
				didProduceSnapshot: output.didProduceSnapshot
			)
		}
		let commitViewModel = CommitViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				changesUseCase: dependencies.commitUseCase,
				repositoryURL: { output.repositoryURL },
				planningActions: planningViewModel.map { model in
					CommitPlanningActions(
						isCommitting: { model.isCommitting }, apply: model.apply,
						onDisappear: model.onDisappear)
				}
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError,
				didChangeAmendingCommit: { [weak changesViewModel] isAmending in
					changesViewModel?.didSetAmendingCommit(isAmending)
				}
			)
		)
		let treeViewModel = RepositoryTreeViewModel(
			dependencies: .init(contentUseCase: dependencies.treeUseCase)
		)
		let historyViewModel = HistoryViewModel(
			dependencies: .init(
				changesUseCase: dependencies.diffUseCase,
				preferences: diffPreferences,
				repositoryURL: { output.repositoryURL }
			),
			didReceiveError: output.didReceiveError
		)
		let stashesViewModel = StashesViewModel(
			dependencies: .init(
				useCase: dependencies.stashesUseCase,
				preferences: diffPreferences,
				repositoryURL: { output.repositoryURL }
			),
			actions: .init(
				didProduceSnapshot: output.didProduceSnapshot,
				didReceiveError: output.didReceiveError
			)
		)
		output.stashesViewModel = stashesViewModel
		let navigation = WorkspaceNavigation(
			activate: {
				[
					weak historyViewModel, weak referencesViewModel, weak remotesViewModel,
					weak stashesViewModel
				]
				selection in
				switch selection {
				case .section:
					return true
				case .branch(let id):
					guard let referencesViewModel,
						let branch = referencesViewModel.branches.first(where: { $0.id == id }),
						historyViewModel?.focusCommit(for: branch) == true
					else {
						return false
					}
					referencesViewModel.selectedBranchID = id
					return true
				case .remote(let id):
					remotesViewModel?.selectedRemoteID = id
					return true
				case .remoteBranch(let id):
					guard let remotesViewModel,
						let branch = remotesViewModel.remoteBranches.first(where: { $0.id == id }),
						historyViewModel?.focusCommit(for: branch) == true
					else {
						return false
					}
					remotesViewModel.selectedRemoteID = branch.remoteName
					return true
				case .tag(let id):
					guard let tag = referencesViewModel?.tags.first(where: { $0.id == id }) else {
						return false
					}
					return historyViewModel?.focusCommit(for: tag) == true
				case .stash(let id):
					guard let stashesViewModel, stashesViewModel.stashes.contains(where: { $0.id == id })
					else { return false }
					stashesViewModel.didSelectStash(id)
					return true
				}
			},
			focusConflict: { [weak changesViewModel] conflict in
				await changesViewModel?.focusConflict(conflict)
			}
		)
		output.navigation = navigation
		let viewModel = WorkspaceViewModel(
			dependencies: .init(
				contentUseCase: dependencies.contentUseCase,
				canAutomaticallyRefresh: {
					[
						weak changesViewModel, weak changesDiffViewModel,
						weak commitViewModel, weak conflictViewModel,
						weak operationViewModel,
						weak referencesViewModel, weak syncViewModel, weak remotesViewModel,
						weak stashesViewModel,
					] in
					guard
						let changesViewModel,
						let changesDiffViewModel,
						let commitViewModel,
						let conflictViewModel,
						let operationViewModel,
						let referencesViewModel,
						let syncViewModel,
						let remotesViewModel,
						let stashesViewModel
					else {
						return false
					}
					return !changesViewModel.isLoading
						&& !changesDiffViewModel.isLoading
						&& !changesDiffViewModel.isApplyingAction
						&& !commitViewModel.isMutating
						&& !conflictViewModel.isLoading
						&& !operationViewModel.isLoading
						&& !referencesViewModel.isLoading
						&& !syncViewModel.isBlockingLocalRefresh
						&& !remotesViewModel.isLoading
						&& !stashesViewModel.isLoading
				}
			),
			actions: .init(
				resetContent: {
					[
						weak changesViewModel, weak changesDiffViewModel,
						weak commitViewModel, weak conflictViewModel,
						weak historyViewModel,
						weak operationViewModel, weak referencesViewModel, weak syncViewModel,
						weak remotesViewModel,
						weak stashesViewModel, weak treeViewModel
					] in
					changesViewModel?.reset()
					changesDiffViewModel?.reset()
					commitViewModel?.reset()
					conflictViewModel?.reset()
					historyViewModel?.reset()
					operationViewModel?.reset()
					referencesViewModel?.reset()
					syncViewModel?.reset()
					remotesViewModel?.reset()
					stashesViewModel?.reset()
					treeViewModel?.reset()
				},
				distributeSnapshot: {
					[
						weak changesViewModel, weak commitViewModel, weak conflictViewModel,
						weak historyViewModel,
						weak operationViewModel, weak referencesViewModel, weak syncViewModel,
						weak remotesViewModel,
						weak stashesViewModel, weak treeViewModel
					]
					snapshot,
					repositoryURL,
					revalidatesSelectedContent in
					conflictViewModel?.apply(
						snapshot,
						revalidatesSelectedContent: revalidatesSelectedContent
					)
					changesViewModel?.apply(
						snapshot,
						revalidatesSelectedDiff: revalidatesSelectedContent
					)
					commitViewModel?.apply(snapshot)
					historyViewModel?.apply(snapshot)
					operationViewModel?.apply(snapshot)
					referencesViewModel?.apply(snapshot)
					syncViewModel?.apply(snapshot)
					remotesViewModel?.apply(snapshot)
					stashesViewModel?.apply(snapshot)
					treeViewModel?.apply(snapshot, repositoryURL: repositoryURL)
				},
				refreshDiffPresentation: {
					[weak changesDiffViewModel, weak historyViewModel, weak stashesViewModel] in
					changesDiffViewModel?.didChangeDiffOptions()
					historyViewModel?.didChangeDiffOptions()
					stashesViewModel?.didChangeDiffOptions()
				}
			),
			navigation: navigation,
			repositoryURL: repositoryURL
		)
		output.workspaceViewModel = viewModel
		let commitActions = RepositoryCommitActions(
			cherryPick: operationViewModel.didPresentCherryPick,
			revert: operationViewModel.didPresentRevert,
			createBranch: referencesViewModel.didPresentNewBranch,
			checkoutCommit: referencesViewModel.didPresentCheckoutCommit,
			createTag: referencesViewModel.didPresentNewTag,
			reset: operationViewModel.didPresentReset
		)
		let focusedActionsViewModel = RepositoryFocusedActionsViewModel(
			dependencies: .init(
				operationState: { operationViewModel.operationState },
				canCreateBranch: {
					referencesViewModel.canCreateBranch && !operationViewModel.isLoading
						&& !syncViewModel.isBlockingLocalRefresh
				},
				canFetch: {
					syncViewModel.canFetch && !operationViewModel.isLoading && !referencesViewModel.isLoading
				},
				canPull: {
					syncViewModel.canPull && !operationViewModel.isLoading && !referencesViewModel.isLoading
				},
				canPush: {
					syncViewModel.canPush && !operationViewModel.isLoading && !referencesViewModel.isLoading
				},
				pushRemoteNames: { syncViewModel.pushRemoteChoices },
				canStageSelection: {
					navigation.selectedSection == .changes && changesViewModel.canStageSelection
				},
				canUnstageSelection: {
					navigation.selectedSection == .changes && changesViewModel.canUnstageSelection
				},
				canStageAllChanges: {
					navigation.selectedSection == .changes && changesViewModel.canStageAllChanges
				},
				canUnstageAllChanges: {
					navigation.selectedSection == .changes && changesViewModel.canUnstageAllChanges
				},
				selectedBranch: {
					guard let branch = referencesViewModel.selectedBranch,
						navigation.sidebarSelection == .branch(id: branch.id),
						navigation.expandedGroups.contains(.branches)
					else { return nil }
					return branch
				},
				selectedCommit: {
					guard navigation.selectedSection == .history || navigation.selectedSection == .branches,
						!operationViewModel.isLoading, !referencesViewModel.isLoading,
						!syncViewModel.isBlockingLocalRefresh, !viewModel.isLoadingContent
					else { return nil }
					return historyViewModel.visibleSelectedCommit
				},
				selectedRemote: {
					navigation.selectedSection == .remotes ? remotesViewModel.selectedRemote : nil
				}
			),
			actions: .init(
				refresh: viewModel.didRequestRefresh,
				newBranch: { referencesViewModel.didPresentNewBranch() },
				fetchAll: syncViewModel.didRequestFetchAll,
				pull: syncViewModel.didRequestPull,
				push: syncViewModel.didRequestPush,
				stageSelectedChanges: changesViewModel.didRequestStageSelectedChanges,
				unstageSelectedChanges: changesViewModel.didRequestUnstageSelectedChanges,
				stageAllChanges: changesViewModel.didRequestStageAllChanges,
				unstageAllChanges: changesViewModel.didRequestUnstageAllChanges,
				viewConflicts: operationViewModel.didViewConflicts,
				performOperationAction: operationViewModel.didPerformOperationAction,
				presentOperationAction: operationViewModel.didPresentOperationAction,
				rebase: { operationViewModel.didRequestRebase(onto: $0) },
				renameBranch: referencesViewModel.didPresentBranchRename,
				cherryPick: operationViewModel.didPresentCherryPick,
				revert: operationViewModel.didPresentRevert,
				reset: operationViewModel.didPresentReset,
				addRemote: remotesViewModel.didPresentAddRemote,
				renameRemote: remotesViewModel.didPresentRename,
				editRemote: remotesViewModel.didPresentEditor,
				deleteRemote: remotesViewModel.didPresentDeletion
			)
		)
		return RepositoryWorkspace(
			viewModel: viewModel,
			changesViewModel: changesViewModel,
			changesDiffViewModel: changesDiffViewModel,
			commitViewModel: commitViewModel,
			planningViewModel: planningViewModel,
			conflictViewModel: conflictViewModel,
			historyViewModel: historyViewModel,
			operationViewModel: operationViewModel,
			referencesViewModel: referencesViewModel,
			syncViewModel: syncViewModel,
			remotesViewModel: remotesViewModel,
			stashesViewModel: stashesViewModel,
			treeViewModel: treeViewModel,
			diffPreferences: diffPreferences,
			changesDiffSearchState: changesDiffSearchState,
			historyDiffSearchState: historyDiffSearchState,
			stashesDiffSearchState: stashesDiffSearchState,
			commitActions: commitActions,
			focusedActionsViewModel: focusedActionsViewModel
		)
	}
}
