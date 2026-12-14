import SwiftUI

struct RepositoryTreeList: View {
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@FocusState private var isTreeFocused: Bool
	let viewModel: RepositoryTreeViewModel

	var body: some View {
		VStack(spacing: 0) {
			List(selection: fileSelection) {
				ForEach(viewModel.visibleTreeItems) { item in
					RepositoryTreeRow(
						item: item,
						isExpanded: viewModel.expandedTreeNodeIDs.contains(item.id),
						onToggleExpansion: {
							viewModel.setTreeNode(
								item.id,
								isExpanded: !viewModel.expandedTreeNodeIDs.contains(item.id)
							)
						}
					)
					.tag(item.id)
					.listRowSeparator(.hidden)
					.listRowInsets(.init(top: 1, leading: 8, bottom: 1, trailing: 10))
				}
			}
			.listStyle(.plain)
			.focused($isTreeFocused)
			.onKeyPress(.rightArrow) { navigate(forward: true) }
			.onKeyPress(.leftArrow) { navigate(forward: false) }
		}
		.defaultFocus($isTreeFocused, true)
		.safeAreaInset(edge: .top, spacing: 0) {
			RepositoryTreeHeader(fileCount: viewModel.fileCount)
		}
		.safeAreaInset(edge: .bottom, spacing: 0) {
			RepositoryTreeSelectionBar(viewModel: viewModel)
		}
	}

	private var fileSelection: Binding<String?> {
		Binding(
			get: { viewModel.selectedTreeNodeID },
			set: { viewModel.didSelectTreeNode(id: $0) })
	}

	private func navigate(forward: Bool) -> KeyPress.Result {
		let handled = withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 1)) {
			viewModel.navigateHorizontally(forward: forward)
		}
		return handled ? .handled : .ignored
	}
}
