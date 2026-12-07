import FeatureRepositorySidebarInterface
import Observation
import SharedRepositoryStateInterface

@MainActor
@Observable
final class WorkspaceNavigation {
	private enum Destination {
		case selected(RepositorySidebarSelection)
		case withoutSelection(WorkspaceSection)
	}

	private var destination: Destination = .selected(.section(.changes))
	private(set) var expandedGroups = Set(RepositorySidebarGroupKind.allCases)
	private let activate: @MainActor (RepositorySidebarSelection) -> Bool
	private let focusConflict: @MainActor (GitConflict) async -> Void
	@ObservationIgnored private var selectionTask: Task<Void, Never>?
	@ObservationIgnored private var conflictFocusTask: Task<Void, Never>?

	init(
		activate: @escaping @MainActor (RepositorySidebarSelection) -> Bool = { _ in true },
		focusConflict: @escaping @MainActor (GitConflict) async -> Void = { _ in }
	) {
		self.activate = activate
		self.focusConflict = focusConflict
	}

	deinit {
		selectionTask?.cancel()
		conflictFocusTask?.cancel()
	}

	var selectedSection: WorkspaceSection {
		switch destination {
		case .selected(let selection): selection.destinationSection
		case .withoutSelection(let section): section
		}
	}

	var sidebarSelection: RepositorySidebarSelection? {
		guard case .selected(let selection) = destination else { return nil }
		return selection
	}

	func requestSidebarSelection(_ selection: RepositorySidebarSelection?) {
		selectionTask?.cancel()
		selectionTask = Task { [weak self] in
			await Task.yield()
			guard let self, !Task.isCancelled else { return }
			selectionTask = nil
			selectSidebarItem(selection)
		}
	}

	func selectSidebarItem(_ selection: RepositorySidebarSelection?) {
		selectionTask?.cancel()
		selectionTask = nil
		guard selection != sidebarSelection else { return }
		if let selection {
			guard activate(selection) else { return }
			conflictFocusTask?.cancel()
			destination = .selected(selection)
		} else {
			destination = .withoutSelection(selectedSection)
		}
	}

	func showConflict(_ conflict: GitConflict) {
		selectSidebarItem(.section(.changes))
		conflictFocusTask?.cancel()
		conflictFocusTask = Task { [focusConflict] in await focusConflict(conflict) }
	}

	func didDeleteTag(id: String) {
		if sidebarSelection == .tag(id: id) { selectSidebarItem(nil) }
	}

	func setSidebarGroup(_ group: RepositorySidebarGroupKind, isExpanded: Bool) {
		if isExpanded {
			expandedGroups.insert(group)
		} else {
			expandedGroups.remove(group)
		}
	}

	func resetForRepositoryChange() {
		cancelPendingNavigation()
		destination = .selected(.section(selectedSection))
		expandedGroups = Set(RepositorySidebarGroupKind.allCases)
	}

	func cancelPendingNavigation() {
		selectionTask?.cancel()
		selectionTask = nil
		conflictFocusTask?.cancel()
		conflictFocusTask = nil
	}
}
