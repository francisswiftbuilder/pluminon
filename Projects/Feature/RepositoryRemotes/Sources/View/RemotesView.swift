import CoreRepositoryUI
import SwiftUI

public struct RemotesView<SyncControls: View>: View {
	private let viewModel: RemotesViewModel
	private let syncControls: (String?) -> SyncControls
	private let isRepositoryMutating: Bool

	public init(
		viewModel: RemotesViewModel,
		isRepositoryMutating: Bool = false,
		@ViewBuilder syncControls: @escaping (String?) -> SyncControls
	) {
		self.viewModel = viewModel
		self.syncControls = syncControls
		self.isRepositoryMutating = isRepositoryMutating
	}

	public var body: some View {
		Group {
			if viewModel.remotes.isEmpty {
				EmptyStateView(
					title: "No Remotes",
					message: "Add a remote to sync this repository.",
					systemImage: "network"
				)
			} else {
				List(
					selection: Binding(
						get: { viewModel.selectedRemoteID },
						set: { viewModel.selectedRemoteID = $0 }
					)
				) {
					ForEach(viewModel.remotes) { remote in
						RemoteRow(remote: remote)
							.tag(remote.id)
							.listRowSeparator(.hidden)
							.contextMenu {
								Button("Rename…", systemImage: "pencil") {
									viewModel.didPresentRename(remote)
								}
								Button("Edit URLs…", systemImage: "link") {
									viewModel.didPresentEditor(remote)
								}
								Divider()
								Button("Delete Remote…", systemImage: "trash", role: .destructive) {
									viewModel.didPresentDeletion(remote)
								}
							}
					}
				}
				.listStyle(.inset)
			}
		}
		.safeAreaInset(edge: .top, spacing: 0) {
			VStack(spacing: 0) {
				HStack {
					Text("Remotes").font(.headline)
					Spacer()
					Text("\(viewModel.remotes.count)").foregroundStyle(.secondary)
				}
				.padding(.horizontal, 12)
				.frame(height: 52)
				.background(.bar)
				Divider()
			}
		}
		.safeAreaInset(edge: .bottom) {
			HStack(spacing: 10) {
				Button("Add Remote…", systemImage: "plus", action: viewModel.didPresentAddRemote)
				Spacer()
				syncControls(viewModel.selectedRemote?.name)
			}
			.padding(.horizontal, 12)
			.padding(.vertical, 10)
			.background(.bar)
			.disabled(isRepositoryMutating)
		}
	}
}
