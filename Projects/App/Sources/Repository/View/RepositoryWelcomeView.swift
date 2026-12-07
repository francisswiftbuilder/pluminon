import DomainRepositoryTabsInterface
import FeatureGitAccount
import FeatureGitHubBrowser
import FeatureRepositoryWelcome
import FeatureRepositoryWelcomeInterface
import SwiftUI

struct RepositoryWelcomeView: View {
	let source: RepositoryWelcomeSource
	let accountViewModel: GitAccountViewModel
	let repositories: [SavedRepository]
	let isWorking: Bool
	let onOpenRepository: () -> Void
	let onOpenSavedRepository: (UUID) -> Void
	let onRemoveSavedRepository: (UUID) -> Void
	let onCloneRepository: (String) -> Void
	let onCancel: () -> Void

	var body: some View {
		RepositoryWelcomeContainerView(
			source: source, repositories: repositories, isWorking: isWorking,
			onOpenRepository: onOpenRepository, onOpenSavedRepository: onOpenSavedRepository,
			onRemoveSavedRepository: onRemoveSavedRepository, onCancel: onCancel
		) {
			RepositoryGitHubBrowserView(
				accountViewModel: RepositoryGitHubBrowserState(model: accountViewModel),
				isWorking: isWorking,
				cloneRemoteURL: RepositoryWindowViewModel.cloneRemoteURL,
				onOpenRepository: onOpenRepository, onClone: onCloneRepository, onCancel: onCancel
			)
		}
	}
}
