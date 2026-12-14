import SwiftUI

struct RepositoryFocusedActionsModifier: ViewModifier {
	let workspace: RepositoryWorkspace

	private var actions: RepositoryFocusedActions {
		var actions = workspace.focusedActionsViewModel.focusedActions
		actions.pullTitle = workspace.syncViewModel.pullTitle
		actions.pushTitle = workspace.syncViewModel.pushTitle()
		actions.stageAllTitle = workspace.changesViewModel.stageAllTitle
		actions.unstageAllTitle = workspace.changesViewModel.unstageAllTitle
		actions.saveStash = { [navigation = workspace.viewModel.navigation] in
			navigation.selectSidebarItem(.section(.stashes))
		}
		return actions
	}

	func body(content: Content) -> some View {
		content.focusedSceneValue(\.repositoryActions, actions)
	}
}
