import FeatureRepositoryOperations
import FeatureRepositoryReferences
import FeatureRepositoryRemotes
import FeatureRepositorySync
import SwiftUI

struct WorkspaceView: View {
	let workspace: RepositoryWorkspace

	var body: some View {
		RepositoryReferencesPresentationHost(
			viewModel: workspace.referencesViewModel,
			onConfirmDeleteTag: { workspace.viewModel.navigation.didDeleteTag(id: $0.id) }
		) {
			RepositorySyncPresentationHost(viewModel: workspace.syncViewModel) {
				RepositoryRemotePresentationHost(viewModel: workspace.remotesViewModel) {
					RepositoryOperationPresentationHost(viewModel: workspace.operationViewModel) {
						WorkspaceDetail(
							viewModel: workspace.viewModel,
							changesViewModel: workspace.changesViewModel,
							changesDiffViewModel: workspace.changesDiffViewModel,
							commitViewModel: workspace.commitViewModel,
							planningViewModel: workspace.planningViewModel,
							conflictViewModel: workspace.conflictViewModel,
							historyViewModel: workspace.historyViewModel,
							operationViewModel: workspace.operationViewModel,
							referencesViewModel: workspace.referencesViewModel,
							syncViewModel: workspace.syncViewModel,
							remotesViewModel: workspace.remotesViewModel,
							stashesViewModel: workspace.stashesViewModel,
							treeViewModel: workspace.treeViewModel,
							diffPreferences: workspace.diffPreferences,
							changesDiffSearchState: workspace.changesDiffSearchState,
							historyDiffSearchState: workspace.historyDiffSearchState,
							stashesDiffSearchState: workspace.stashesDiffSearchState,
							commitActions: workspace.commitActions
						)
					}
				}
			}
		}
		.modifier(
			RepositoryMonitoringModifier(
				viewModel: workspace.viewModel, syncViewModel: workspace.syncViewModel)
		)
		.onAppear {
			workspace.onAppear()
		}
		.onDisappear {
			workspace.onDisappear()
		}
		.modifier(
			RepositoryFocusedActionsModifier(
				viewModel: workspace.focusedActionsViewModel
			)
		)
	}
}
