import FeatureRepositorySync
import SwiftUI

struct RemoteActionBar: View {
	let syncViewModel: RepositorySyncViewModel
	let preferredRemoteName: String?

	var body: some View {
		ViewThatFits(in: .horizontal) {
			HStack(spacing: 10) { controls }
			VStack(alignment: .trailing, spacing: 6) { controls }
		}
	}

	@ViewBuilder
	private var controls: some View {
		Button(syncViewModel.pullTitle, systemImage: "arrow.down") {
			syncViewModel.didRequestPull()
		}
		.disabled(!syncViewModel.canPull)
		.help(syncViewModel.pullTitle)

		RepositoryPushMenu(
			viewModel: syncViewModel,
			preferredRemoteName: preferredRemoteName
		)
		.disabled(preferredRemoteName == nil)
	}
}
