import CoreRepositoryUI
import DomainRepositoryDiffInterface
import SharedGitDiffInterface
import SharedRepositoryStateInterface
import SwiftUI

public struct ChangesListView<ConflictMenuContent: View>: View {
	@Bindable private var viewModel: ChangesViewModel
	private let onOpenConflict: (GitConflict) -> Void
	private let conflictActions: (GitConflict) -> ConflictMenuContent

	public init(
		viewModel: ChangesViewModel,
		onOpenConflict: @escaping (GitConflict) -> Void,
		@ViewBuilder conflictActions: @escaping (GitConflict) -> ConflictMenuContent
	) {
		_viewModel = Bindable(wrappedValue: viewModel)
		self.conflictActions = conflictActions
		self.onOpenConflict = onOpenConflict
	}

	public var body: some View {
		changeList
			.safeAreaInset(edge: .top, spacing: 0) {
				VStack(spacing: 0) {
					titleHeader
					Divider()
				}
			}
			.confirmationDialog(
				viewModel.pendingConfirmation?.title ?? "Confirm Changes",
				isPresented: pendingConfirmationPresentation
			) {
				if let confirmation = viewModel.pendingConfirmation {
					Button(confirmation.actionTitle, role: .destructive) {
						viewModel.didConfirmPendingConfirmation()
					}
				}
				Button("Cancel", role: .cancel) {
					viewModel.didDismissPendingConfirmation()
				}
			} message: {
				Text(viewModel.pendingConfirmation?.message ?? "")
			}
	}

	private var pendingConfirmationPresentation: Binding<Bool> {
		Binding(
			get: { viewModel.pendingConfirmation != nil },
			set: { isPresented in
				if !isPresented {
					viewModel.didDismissPendingConfirmation()
				}
			}
		)
	}

	private var titleHeader: some View {
		HStack(alignment: .center) {
			VStack(alignment: .leading, spacing: 2) {
				Text("Changes")
					.font(.headline)
				Text(navigationSubtitle)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			Spacer(minLength: 8)
		}
		.padding(.horizontal, 12)
		.frame(height: 52)
		.background(.bar)
	}

	private var navigationSubtitle: String {
		if viewModel.isFiltering {
			return "\(viewModel.matchingCount) of \(viewModel.listedPaths.count) files"
		}
		guard viewModel.isAmendingCommit else {
			return "\(viewModel.changes.count) working tree items"
		}
		return
			"\(viewModel.displayedWorkingTreeChanges.count) working tree items · \(viewModel.amendChanges.count) in amend"
	}

	private var changeList: some View {
		Group {
			if viewModel.conflicts.isEmpty, viewModel.displayedWorkingTreeChanges.isEmpty,
				!viewModel.isAmendingCommit || viewModel.amendChanges.isEmpty
			{
				EmptyStateView(
					title: "Working Tree Clean",
					systemImage: "checkmark.circle"
				)
			} else {
				List(selection: selectedChangesBinding) {
					if viewModel.isFiltering && viewModel.matchingCount == 0 {
						VStack(alignment: .leading, spacing: 8) {
							Text("No matching files").foregroundStyle(.secondary)
							Button("Clear Filter") { viewModel.filterText = "" }
								.buttonStyle(.link)
						}
						.padding(.vertical, 12)
					}
					conflictSection
					amendSection
					workingTreeSection(
						title: "Staged",
						changes: viewModel.filteredStagedChanges,
						source: .staged
					)
					workingTreeSection(
						title: "Unstaged",
						changes: viewModel.filteredUnstagedChanges,
						source: .unstaged
					)
				}
				.listStyle(.plain)
				.safeAreaInset(edge: .bottom) {
					HStack {
						TextField("Filter Files", text: $viewModel.filterText)
							.textFieldStyle(.roundedBorder)
						if viewModel.isFiltering {
							Button("Clear Filter", systemImage: "xmark.circle.fill") { viewModel.filterText = "" }
								.labelStyle(.iconOnly)
								.buttonStyle(.plain)
								.help("Clear Filter")
						}
					}
					.padding(10)
					.background(.bar)
				}
			}
		}
	}

	@ViewBuilder
	private var conflictSection: some View {
		if !viewModel.filteredConflicts.isEmpty {
			Section {
				ForEach(viewModel.filteredConflicts) { conflict in
					ConflictRow(conflict: conflict) {
						onOpenConflict(conflict)
					}
					.tag(WorkspaceChangeSelection.conflict(conflict.path))
					.listRowSeparator(.hidden)
					.contextMenu { conflictActions(conflict) }
				}
			} header: {
				ChangeListSectionHeader(title: "Conflicts", count: viewModel.filteredConflicts.count)
			}
		}
	}

	@ViewBuilder
	private var amendSection: some View {
		if viewModel.isAmendingCommit, !viewModel.filteredAmendChanges.isEmpty {
			Section {
				ForEach(viewModel.filteredAmendChanges) { change in
					AmendChangeRow(change: change)
						.tag(WorkspaceChangeSelection.amend(change.id))
						.listRowSeparator(.hidden)
						.contextMenu { amendContextMenu(for: change) }
				}
			} header: {
				ChangeListSectionHeader(
					title: "Included in Amended Commit",
					count: viewModel.filteredAmendChanges.count
				)
			}
		}
	}

	@ViewBuilder
	private func workingTreeSection(
		title: String,
		changes: [WorkingTreeChange],
		source: GitDiffSource
	) -> some View {
		if !changes.isEmpty {
			Section {
				ForEach(changes) { change in
					ChangeRow(
						change: change,
						state: source == .staged ? change.indexState : change.workingTreeState,
						isStaged: source == .staged
					)
					.id(changeSelection(change, source: source))
					.tag(changeSelection(change, source: source))
					.listRowSeparator(.hidden)
					.contextMenu { changeContextMenu(for: change, source: source) }
				}
			} header: {
				ChangeListSectionHeader(title: title, count: changes.count)
			}
		}
	}

	private var selectedChangesBinding: Binding<Set<WorkspaceChangeSelection>> {
		Binding(
			get: { viewModel.selectedChangeIDs },
			set: { selections in
				Task { await viewModel.didSelectChanges(selections) }
			}
		)
	}

	@ViewBuilder
	private func changeContextMenu(
		for change: WorkingTreeChange,
		source: GitDiffSource
	) -> some View {
		let changes = contextChanges(for: change, source: source)
		if source == .unstaged {
			Button("Stage Changes", systemImage: "plus.circle") {
				viewModel.didRequestStage(changes)
			}
			.disabled(viewModel.isLoading)
		}
		if source == .staged, !viewModel.isAmendingCommit {
			Button("Unstage Changes", systemImage: "minus.circle") {
				viewModel.didRequestUnstage(changes)
			}
			.disabled(viewModel.isLoading)
		}
		if source == .unstaged {
			Divider()
			Button("Discard Changes…", systemImage: "trash", role: .destructive) {
				viewModel.didPresentDiscardConfirmation(for: changes)
			}
			.disabled(viewModel.isLoading)
		}
	}

	@ViewBuilder
	private func amendContextMenu(for change: GitAmendChange) -> some View {
		let changes = contextAmendChanges(for: change)
		Button("Unstage Changes", systemImage: "minus.circle") {
			viewModel.didRequestUnstageFromAmend(changes)
		}
		.disabled(viewModel.isLoading)
	}

	private func contextChanges(
		for change: WorkingTreeChange,
		source: GitDiffSource
	) -> [WorkingTreeChange] {
		let selection = changeSelection(change, source: source)
		guard viewModel.selectedChangeIDs.contains(selection) else { return [change] }
		return source == .staged ? viewModel.selectedStagedChanges : viewModel.selectedUnstagedChanges
	}

	private func changeSelection(
		_ change: WorkingTreeChange,
		source: GitDiffSource
	) -> WorkspaceChangeSelection {
		source == .staged ? .staged(change.id) : .unstaged(change.id)
	}

	private func contextAmendChanges(for change: GitAmendChange) -> [GitAmendChange] {
		guard viewModel.selectedChangeIDs.contains(.amend(change.id)) else { return [change] }
		return viewModel.selectedAmendChanges
	}
}
