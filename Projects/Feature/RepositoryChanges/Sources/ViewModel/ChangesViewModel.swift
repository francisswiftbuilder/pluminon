import DomainRepositoryChangesInterface
import DomainRepositoryContentInterface
import DomainRepositoryDiffInterface
import FeatureRepositoryChangesInterface
import Foundation
import Observation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

@MainActor
@Observable
public final class ChangesViewModel {
	public typealias Actions = ChangesActions

	public typealias Dependencies = ChangesDependencies

	public var selectedChangeIDs: Set<WorkspaceChangeSelection> = []
	public private(set) var diffRevision = 0
	var filterText = "" {
		didSet {
			guard filterText != oldValue else { return }
			preserveSelection()
		}
	}
	private(set) var isAmendingCommit = false
	private var snapshotState = ChangesSnapshotState.empty
	public private(set) var isLoading = false
	var pendingConfirmation: ChangesConfirmation?

	private let dependencies: Dependencies
	private let actions: Actions
	@ObservationIgnored private var mutationTask: Task<Void, Never>?
	private var activeMutationRequestID: Int?
	private var mutationRequestSequence = 0

	public init(
		dependencies: Dependencies,
		actions: Actions
	) {
		self.dependencies = dependencies
		self.actions = actions
	}

	private var contentUseCase: any RepositoryContentUseCase {
		dependencies.contentUseCase
	}

	private var changesUseCase: any RepositoryChangesUseCase {
		dependencies.changesUseCase
	}

	private var repositoryURL: @MainActor () -> URL? {
		dependencies.repositoryURL
	}

	private var didProduceSnapshot: @MainActor (RepositorySnapshot) -> Void {
		actions.didProduceSnapshot
	}

	private var didReceiveError: @MainActor (String) -> Void {
		actions.didReceiveError
	}

	private var didSelectConflict: @MainActor (GitConflict?) -> Void {
		actions.didSelectConflict
	}

	private var didSelectDiff: @MainActor (ChangesDiffSelection?, Bool) -> Void {
		actions.didSelectDiff
	}

	deinit {
		mutationTask?.cancel()
	}

	public var changes: [WorkingTreeChange] {
		snapshotState.changes
	}

	var amendChanges: [GitAmendChange] {
		snapshotState.amendChanges
	}

	public var conflicts: [GitConflict] {
		snapshotState.conflicts
	}

	var selectedStagedChanges: [WorkingTreeChange] {
		unstageableChanges.filter { selectedChangeIDs.contains(.staged($0.id)) }
	}

	var selectedUnstagedChanges: [WorkingTreeChange] {
		stageableChanges.filter { selectedChangeIDs.contains(.unstaged($0.id)) }
	}

	public var selectedDiffItems: [ChangesDiffSelection] {
		var items: [ChangesDiffSelection] = []
		for change in selectedStagedChanges {
			items.append(.workingTree(.staged(change.id), change, .staged))
		}
		for change in selectedUnstagedChanges {
			items.append(.workingTree(.unstaged(change.id), change, .unstaged))
		}
		for change in selectedAmendChanges {
			items.append(.amend(.amend(change.id), change))
		}
		return items
	}

	public var selectedFilePaths: [String] {
		Set(selectedChangeIDs.map(\.changeID)).sorted()
	}

	var selectedChanges: [WorkingTreeChange] {
		let identifiers = Set(selectedChangeIDs.map(\.changeID))
		return changes.filter { identifiers.contains($0.id) }
	}

	var selectedStageableChanges: [WorkingTreeChange] {
		selectedUnstagedChanges.filter(\.hasWorkingTreeChange)
	}

	public var canStageSelection: Bool {
		!isLoading && !selectedStageableChanges.isEmpty
	}

	public var canUnstageSelection: Bool {
		!isLoading
			&& (isAmendingCommit ? !selectedAmendChanges.isEmpty : !selectedStagedChanges.isEmpty)
	}

	public var canStageAllChanges: Bool {
		!isLoading && !stageableChanges.isEmpty
	}

	public var canUnstageAllChanges: Bool {
		!isLoading && (isAmendingCommit ? !amendChanges.isEmpty : !unstageableChanges.isEmpty)
	}

	public var stageAllTitle: String { "Stage All Changes (\(stageableChanges.count))" }
	public var unstageAllTitle: String { "Unstage All Changes (\(includedCount))" }
	public var includedCount: Int { isAmendingCommit ? amendChanges.count : unstageableChanges.count }
	public var hiddenIncludedCount: Int {
		guard isFiltering else { return 0 }
		return includedCount
			- (isAmendingCommit ? filteredAmendChanges.count : filteredStagedChanges.count)
	}

	var isFiltering: Bool { !filterText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

	var listedPaths: Set<String> {
		var paths = Set(displayedWorkingTreeChanges.map(\.path))
		paths.formUnion(conflicts.map(\.path))
		if isAmendingCommit { paths.formUnion(amendChanges.map(\.path)) }
		return paths
	}

	var matchingCount: Int { listedPaths.filter { matchesFilter(path: $0) }.count }

	func didRequestStageVisible() {
		guard !isLoading, !filteredUnstagedChanges.isEmpty else { return }
		didRequestStage(filteredUnstagedChanges)
	}

	func didRequestUnstageVisible() {
		guard !isLoading else { return }
		if isAmendingCommit {
			guard !filteredAmendChanges.isEmpty else { return }
			didRequestUnstageFromAmend(filteredAmendChanges)
		} else if !filteredStagedChanges.isEmpty {
			didRequestUnstage(filteredStagedChanges)
		}
	}

	public func focusConflict(_ conflict: GitConflict) async {
		if !matchesFilter(path: conflict.path) { filterText = "" }
		await didSelectChanges([.conflict(conflict.path)])
	}

	private var stageableChanges: [WorkingTreeChange] {
		let conflictPaths = Set(conflicts.map(\.path))
		return changes.filter { $0.hasWorkingTreeChange && !conflictPaths.contains($0.path) }
	}

	private var unstageableChanges: [WorkingTreeChange] {
		let conflictPaths = Set(conflicts.map(\.path))
		return changes.filter { $0.isStaged && !conflictPaths.contains($0.path) }
	}

	var displayedWorkingTreeChanges: [WorkingTreeChange] {
		guard isAmendingCommit else { return changes }
		return changes.filter(\.hasWorkingTreeChange)
	}

	public var selectedChange: WorkingTreeChange? {
		guard selectedChangeIDs.count == 1, let selection = selectedChangeIDs.first else {
			return nil
		}
		switch selection {
		case .staged(let id), .unstaged(let id):
			return changes.first { $0.id == id }
		case .amend, .conflict:
			return nil
		}
	}

	public var selectedDiffSource: GitDiffSource? {
		guard selectedChangeIDs.count == 1, let selection = selectedChangeIDs.first else {
			return nil
		}
		switch selection {
		case .staged:
			return .staged
		case .unstaged:
			return .unstaged
		case .amend, .conflict:
			return nil
		}
	}

	public var selectedDiffSourceID: String? {
		guard selectedChangeIDs.count == 1, let selection = selectedChangeIDs.first else {
			return nil
		}
		switch selection {
		case .staged(let id): return "staged:\(id)"
		case .unstaged(let id): return "unstaged:\(id)"
		case .amend(let id): return "amend:\(id)"
		case .conflict: return nil
		}
	}

	public var selectedFileState: GitFileState? {
		guard let selectedChange else { return selectedAmendChange?.state }
		switch selectedDiffSource {
		case .staged:
			return selectedChange.indexState
		case .unstaged:
			return selectedChange.workingTreeState
		case .none:
			return nil
		}
	}

	var selectedAmendChanges: [GitAmendChange] {
		amendChanges.filter { selectedChangeIDs.contains(.amend($0.id)) }
	}

	public var selectedAmendChange: GitAmendChange? {
		guard selectedChangeIDs.count == 1 else { return nil }
		return selectedAmendChanges.first
	}

	var filteredConflicts: [GitConflict] {
		conflicts.filter { matchesFilter(path: $0.path) }
	}

	public var selectedConflict: GitConflict? {
		guard selectedChangeIDs.count == 1, case .conflict(let path) = selectedChangeIDs.first else {
			return nil
		}
		return conflicts.first { $0.path == path }
	}

	var filteredStagedChanges: [WorkingTreeChange] {
		isAmendingCommit ? [] : filteredWorkingTreeChanges.filter(\.isStaged)
	}

	var filteredUnstagedChanges: [WorkingTreeChange] {
		filteredWorkingTreeChanges.filter(\.hasWorkingTreeChange)
	}

	var filteredAmendChanges: [GitAmendChange] {
		amendChanges.filter { matchesFilter(path: $0.path) }
	}

	public func apply(
		_ snapshot: RepositorySnapshot,
		revalidatesSelectedDiff: Bool = true
	) {
		let nextState = ChangesSnapshotState(
			changes: snapshot.changes,
			amendChanges: snapshot.amendChanges,
			conflicts: snapshot.operationState.conflicts
		)
		let didChangeState = snapshotState != nextState
		guard didChangeState || revalidatesSelectedDiff else { return }
		diffRevision += 1
		if didChangeState {
			snapshotState = nextState
		}
		preserveSelection(forceReload: didChangeState || revalidatesSelectedDiff)
	}

	public func reset() {
		cancelTasks()
		pendingConfirmation = nil
		didSelectConflict(nil)
		selectedChangeIDs = []
		snapshotState = .empty
		isAmendingCommit = false
		filterText = ""
		didSelectDiff(nil, false)
	}

	func cancelTasks() {
		mutationTask?.cancel()
		mutationTask = nil
		activeMutationRequestID = nil
		isLoading = false
	}

	public func didSelectChanges(_ selections: Set<WorkspaceChangeSelection>) async {
		await Task.yield()
		guard !Task.isCancelled, selectedChangeIDs != selections,
			selections.allSatisfy({ matchesFilter(path: $0.changeID) })
		else { return }
		selectedChangeIDs = selections
		didChangeSelectedChanges()
	}

	func didChangeSelectedChanges(forceReload: Bool = false) {
		guard
			selectedChangeIDs.count == 1,
			let selection = selectedChangeIDs.first
		else {
			didSelectConflict(nil)
			didSelectDiff(nil, false)
			return
		}

		switch selection {
		case .staged(let id), .unstaged(let id):
			didSelectConflict(nil)
			guard let change = changes.first(where: { $0.id == id }) else {
				didSelectDiff(nil, false)
				return
			}
			let source: GitDiffSource = selection.isStaged ? .staged : .unstaged
			didSelectDiff(.workingTree(selection, change, source), forceReload)
		case .amend(let id):
			didSelectConflict(nil)
			guard isAmendingCommit, let change = amendChanges.first(where: { $0.id == id }) else {
				didSelectDiff(nil, false)
				return
			}
			didSelectDiff(.amend(selection, change), forceReload)
		case .conflict(let path):
			guard let conflict = conflicts.first(where: { $0.path == path }) else {
				didSelectConflict(nil)
				didSelectDiff(nil, false)
				return
			}
			didSelectDiff(nil, false)
			didSelectConflict(conflict)
		}
	}

	public func didChangeDiffOptions() {
		guard
			selectedChangeIDs.count == 1,
			let selection = selectedChangeIDs.first
		else {
			didSelectDiff(nil, true)
			return
		}
		switch selection {
		case .staged(let id), .unstaged(let id):
			guard let change = changes.first(where: { $0.id == id }) else { return }
			let source: GitDiffSource = selection.isStaged ? .staged : .unstaged
			didSelectDiff(.workingTree(selection, change, source), true)
		case .amend(let id):
			guard isAmendingCommit, let change = amendChanges.first(where: { $0.id == id }) else {
				return
			}
			didSelectDiff(.amend(selection, change), true)
		case .conflict:
			didSelectDiff(nil, true)
		}
	}

	public func didRequestStageSelectedChanges() {
		guard canStageSelection else { return }
		didRequestStage(selectedStageableChanges)
	}

	public func didRequestUnstageSelectedChanges() {
		guard canUnstageSelection else { return }
		if isAmendingCommit {
			didRequestUnstageFromAmend(selectedAmendChanges)
		} else {
			didRequestUnstage(selectedStagedChanges)
		}
	}

	public func didRequestStageAllChanges() {
		guard canStageAllChanges else { return }
		didRequestStage(stageableChanges)
	}

	public func didRequestUnstageAllChanges() {
		guard canUnstageAllChanges else { return }
		if isAmendingCommit {
			didRequestUnstageFromAmend(amendChanges)
		} else {
			didRequestUnstage(unstageableChanges)
		}
	}

	func didRequestStage(_ requestedChanges: [WorkingTreeChange]) {
		let requestedIDs = Set(requestedChanges.map(\.id))
		let stageableChanges = self.stageableChanges.filter { requestedIDs.contains($0.id) }
		guard let repositoryURL = repositoryURL(), !stageableChanges.isEmpty else { return }
		let selection = Set(
			selectedChangeIDs.map { selection in
				if case .unstaged(let id) = selection, requestedIDs.contains(id) {
					return isAmendingCommit ? WorkspaceChangeSelection.amend(id) : .staged(id)
				}
				return selection
			})
		requestMutation(selecting: selection) {
			try await self.changesUseCase.stage(stageableChanges, at: repositoryURL)
		}
	}

	func didRequestUnstage(_ requestedChanges: [WorkingTreeChange]) {
		let requestedIDs = Set(requestedChanges.map(\.id))
		let stagedChanges = unstageableChanges.filter { requestedIDs.contains($0.id) }
		guard let repositoryURL = repositoryURL(), !stagedChanges.isEmpty else { return }
		let selection = Set(
			selectedChangeIDs.map { selection in
				if case .staged(let id) = selection, requestedIDs.contains(id) {
					return WorkspaceChangeSelection.unstaged(id)
				}
				return selection
			})
		requestMutation(selecting: selection) {
			try await self.changesUseCase.unstage(stagedChanges, at: repositoryURL)
		}
	}

	func didRequestUnstageFromAmend(_ requestedChanges: [GitAmendChange]) {
		let requestedIDs = Set(requestedChanges.map(\.id))
		let requestedAmendChanges = amendChanges.filter { requestedIDs.contains($0.id) }
		guard let repositoryURL = repositoryURL(), !requestedAmendChanges.isEmpty else { return }
		let selection = Set(
			selectedChangeIDs.map { selection in
				if case .amend(let id) = selection, requestedIDs.contains(id) {
					return WorkspaceChangeSelection.unstaged(id)
				}
				return selection
			})
		requestMutation(selecting: selection) {
			try await self.changesUseCase.unstageFromAmend(requestedAmendChanges, at: repositoryURL)
		}
	}

	func didPresentDiscardConfirmation(for changes: [WorkingTreeChange]) {
		guard !isLoading, !changes.isEmpty, let url = repositoryURL() else { return }
		let requestID = beginMutation()
		let useCase = changesUseCase
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				let context = try await useCase.prepareDiscard(for: changes, at: url)
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					repositoryURL() == url
				else { return }
				pendingConfirmation = .discard(context, repositoryURL: url)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					repositoryURL() == url
				else { return }
				didReceiveError(error.localizedDescription)
			}
		}
	}

	public func didSetAmendingCommit(_ isAmending: Bool) {
		guard isAmendingCommit != isAmending else { return }
		isAmendingCommit = isAmending
		preserveSelection()
	}

	func didDismissPendingConfirmation() {
		pendingConfirmation = nil
	}

	public func onDisappear() {
		cancelTasks()
		pendingConfirmation = nil
	}

	func didConfirmPendingConfirmation() {
		guard case .discard(let context, let url) = pendingConfirmation else { return }
		pendingConfirmation = nil
		guard repositoryURL() == url else { return }
		requestMutation {
			try await self.changesUseCase.discard(context, at: url)
		}
	}

	private func requestMutation(
		selecting selection: Set<WorkspaceChangeSelection>? = nil,
		_ operation: @escaping @MainActor () async throws -> RepositorySnapshot
	) {
		guard !isLoading, let expectedRepositoryURL = repositoryURL() else { return }
		mutationTask?.cancel()
		let expectedSelection = selectedChangeIDs
		let expectedAmendingCommit = isAmendingCommit
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				let snapshot = try await operation()
				guard let self, !Task.isCancelled, self.activeMutationRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				if let selection, selectedChangeIDs == expectedSelection,
					isAmendingCommit == expectedAmendingCommit
				{
					selectedChangeIDs = selection
				}
				didProduceSnapshot(snapshot)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, self.activeMutationRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				didReceiveError(error.localizedDescription)
				if let snapshot = try? await contentUseCase.loadSnapshot(at: expectedRepositoryURL) {
					guard !Task.isCancelled, activeMutationRequestID == requestID,
						dependencies.repositoryURL() == expectedRepositoryURL
					else { return }
					didProduceSnapshot(snapshot)
				}
			}
		}
	}

	private func beginMutation() -> Int {
		mutationRequestSequence += 1
		activeMutationRequestID = mutationRequestSequence
		isLoading = true
		return mutationRequestSequence
	}

	private func finishMutation(id: Int) {
		guard activeMutationRequestID == id else { return }
		activeMutationRequestID = nil
		mutationTask = nil
		isLoading = false
	}

	public func didApplyDiffMutation(
		_ refreshedRelatedChanges: [WorkingTreeChange],
		replacing originalChange: WorkingTreeChange,
		source: GitDiffSource
	) {
		let refreshedChanges = mergingWorkingTreeChanges(
			refreshedRelatedChanges,
			replacing: originalChange
		)
		let visibleChanges = refreshedChanges.filter { matchesFilter(path: $0.path) }
		let availableSelections = availableWorkingTreeSelections(in: visibleChanges)
		var refreshedSelection = selectedChangeIDs.intersection(availableSelections)
		if refreshedSelection.isEmpty,
			let fallbackChange = visibleChanges.first(where: {
				source == .staged ? $0.isStaged : $0.hasWorkingTreeChange
			})
		{
			refreshedSelection = [
				source == .staged
					? .staged(fallbackChange.id)
					: .unstaged(fallbackChange.id)
			]
		}
		snapshotState = ChangesSnapshotState(
			changes: refreshedChanges,
			amendChanges: amendChanges,
			conflicts: conflicts
		)
		diffRevision += 1
		selectedChangeIDs = refreshedSelection
		didChangeSelectedChanges(forceReload: true)
	}

	private func mergingWorkingTreeChanges(
		_ refreshedChanges: [WorkingTreeChange],
		replacing originalChange: WorkingTreeChange
	) -> [WorkingTreeChange] {
		let relatedPaths = Set([originalChange.path, originalChange.previousPath].compactMap { $0 })
		let insertionIndex =
			changes.firstIndex { change in
				let paths = Set([change.path, change.previousPath].compactMap { $0 })
				return !relatedPaths.isDisjoint(with: paths)
			} ?? changes.endIndex
		var mergedChanges = changes.filter { change in
			let paths = Set([change.path, change.previousPath].compactMap { $0 })
			return relatedPaths.isDisjoint(with: paths)
		}
		mergedChanges.insert(
			contentsOf: refreshedChanges,
			at: min(insertionIndex, mergedChanges.endIndex)
		)
		return mergedChanges
	}

	private func preserveSelection(forceReload: Bool = false) {
		let visibleChanges = filteredWorkingTreeChanges
		var availableSelections = availableWorkingTreeSelections(in: visibleChanges)
		availableSelections.formUnion(
			filteredConflicts.map { WorkspaceChangeSelection.conflict($0.path) })
		if isAmendingCommit {
			availableSelections.formUnion(
				filteredAmendChanges.map { WorkspaceChangeSelection.amend($0.id) })
		}
		var selection = selectedChangeIDs.intersection(availableSelections)
		if selection.isEmpty, let firstConflict = filteredConflicts.first {
			selection = [.conflict(firstConflict.path)]
		} else if selection.isEmpty,
			!isAmendingCommit,
			let firstStagedChange = visibleChanges.first(where: \.isStaged)
		{
			selection = [.staged(firstStagedChange.id)]
		} else if selection.isEmpty,
			let firstUnstagedChange = visibleChanges.first(where: \.hasWorkingTreeChange)
		{
			selection = [.unstaged(firstUnstagedChange.id)]
		} else if selection.isEmpty,
			isAmendingCommit,
			let firstChangeID = filteredAmendChanges.first?.id
		{
			selection = [.amend(firstChangeID)]
		}
		if selectedChangeIDs != selection {
			selectedChangeIDs = selection
		}
		didChangeSelectedChanges(forceReload: forceReload)
	}

	private func availableWorkingTreeSelections(
		in changes: [WorkingTreeChange]
	) -> Set<WorkspaceChangeSelection> {
		var selections: Set<WorkspaceChangeSelection> = []
		for change in changes {
			if change.isStaged, !isAmendingCommit {
				selections.insert(.staged(change.id))
			}
			if change.hasWorkingTreeChange {
				selections.insert(.unstaged(change.id))
			}
		}
		return selections
	}

	private var filteredWorkingTreeChanges: [WorkingTreeChange] {
		let conflictPaths = Set(conflicts.map(\.path))
		return displayedWorkingTreeChanges.filter {
			!conflictPaths.contains($0.path) && matchesFilter(path: $0.path)
		}
	}

	private func matchesFilter(path: String) -> Bool {
		let query = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !query.isEmpty else { return true }
		return path.localizedCaseInsensitiveContains(query)
	}
}
