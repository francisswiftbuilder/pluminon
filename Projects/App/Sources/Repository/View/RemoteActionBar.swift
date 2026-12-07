import FeatureRepositorySync
import SwiftUI

struct RemoteActionBar: View {
	let syncViewModel: RepositorySyncViewModel
	let preferredRemoteName: String?

	var body: some View {
		HStack(spacing: 10) {

			Button("Pull", systemImage: "arrow.down") {
				syncViewModel.didRequestPull()
			}
			.disabled(preferredRemoteName == nil || !syncViewModel.canPull)

			RepositoryPushMenu(
				viewModel: syncViewModel,
				preferredRemoteName: preferredRemoteName
			)
			.disabled(preferredRemoteName == nil)
		}
	}
}
