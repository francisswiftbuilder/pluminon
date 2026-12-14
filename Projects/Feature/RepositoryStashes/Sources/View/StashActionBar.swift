import SwiftUI

struct StashActionBar: View {
	@Bindable var viewModel: StashesViewModel
	let onDelete: () -> Void

	init(viewModel: StashesViewModel, onDelete: @escaping () -> Void) {
		self.viewModel = viewModel
		self.onDelete = onDelete
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			TextField("Stash message (optional)", text: $viewModel.newStashMessage)
				.textFieldStyle(.roundedBorder)
				.onSubmit { viewModel.didRequestCreateStash() }
			HStack(spacing: 12) {
				if !viewModel.stashes.isEmpty {
					Button("Apply Stash") { viewModel.didRequestApplyStash() }
						.disabled(viewModel.selectedStash == nil || viewModel.isLoading)
					Menu("Stash Options", systemImage: "ellipsis.circle") {
						Button("Apply and Remove") { viewModel.didRequestPopStash() }
						Button("Apply Without Staging") { viewModel.didRequestApplyStash(restoreIndex: false) }
						Button("Apply and Remove Without Staging") {
							viewModel.didRequestPopStash(restoreIndex: false)
						}
						Divider()
						Button("Delete Stash…", role: .destructive, action: onDelete)
					}
					.help(
						"Removing a stash keeps a local recovery reference under refs/pluminon/stash-recovery/."
					)
					.labelStyle(.iconOnly)
					.menuStyle(.borderlessButton)
					.menuIndicator(.hidden)
					.fixedSize()
					.disabled(viewModel.selectedStash == nil || viewModel.isLoading)
				} else if !viewModel.hasChanges {
					Text("No changes to stash").font(.caption).foregroundStyle(.secondary)
				}
				Spacer()
				Toggle("Include Untracked", isOn: $viewModel.includeUntrackedInStash)
					.toggleStyle(.checkbox)
				Button("Save Stash") { viewModel.didRequestCreateStash() }
					.buttonStyle(.borderedProminent)
					.disabled(!viewModel.hasChanges || viewModel.isLoading)
			}
			if let message = viewModel.mutationMessage {
				Text(message).font(.caption).foregroundStyle(.secondary)
			}
		}
		.padding(12)
		.background(.bar)
	}
}
