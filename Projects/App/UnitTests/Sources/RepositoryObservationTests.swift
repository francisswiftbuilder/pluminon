import Foundation
import Observation
import SharedRepositoryStateInterface
import SwiftUI
import Testing

@testable import CoreRepositoryDiff
@testable import CoreRepositorySearch
@testable import FeatureRepositoryHistory
@testable import Pluminon

@MainActor
struct RepositoryObservationTests {
	@Test(arguments: [false, true])
	func filePreviewChangesDoNotInvalidateTheHistorySplit(changesImagePreview: Bool) async throws {
		let workspace = makeRepositoryWorkspace()
		defer { workspace.onDisappear() }
		let model = workspace.historyViewModel
		let commit = GitCommit(
			hash: "1234567890abcdef", shortHash: "1234567", parentHashes: [], author: "Pluminon",
			date: .distantPast, references: [], subject: "Preview selection", body: "")
		model.apply(makeSnapshot(commits: [commit]))
		for _ in 0..<200 {
			if !model.commitGraphItems.isEmpty { break }
			try await Task.sleep(for: .milliseconds(10))
		}
		try #require(model.commitGraphItems.count == 1)
		model.selectedCommitFiles = CommitDiffFileParser.parse(
			["First.swift", "Second.swift"].map { path in
				"""
				diff --git a/\(path) b/\(path)
				--- a/\(path)
				+++ b/\(path)
				@@ -1 +1 @@
				-old
				+new
				"""
			}.joined(separator: "\n"))
		model.selectedCommitFileID = model.selectedCommitFiles.first?.id
		let search = RepositorySearchViewModel()
		let history = HistoryView(
			diffSearchViewModel: RepositoryDiffSearchState(model: search), historyViewModel: model,
			diffPreferences: workspace.diffPreferences, repositoryName: "Pluminon",
			currentBranchStatus: "main", operationState: .normal, isOperationLoading: false,
			canCheckoutCommit: true, remoteNames: [],
			commitActions: RepositoryCommitActions(
				cherryPick: { _ in }, revert: { _ in }, createBranch: { _ in },
				checkoutCommit: { _ in }, createTag: { _ in }, reset: { _ in }),
			onDiffOptionsChanged: {})
		let preview = HistoryCommitDiffView(
			historyViewModel: model, searchViewModel: RepositoryDiffSearchState(model: search),
			preferences: workspace.diffPreferences,
			onOptionsChanged: {})
		await confirmation("Preview changes preserve the split contents", expectedCount: 0) {
			splitChanged in
			await confirmation("Preview observes file and image changes") { previewChanged in
				withObservationTracking {
					_ = history.body
				} onChange: {
					splitChanged()
				}
				withObservationTracking {
					_ = preview.body
				} onChange: {
					previewChanged()
				}
				if changesImagePreview {
					model.isLoadingCommitImageDiff = true
				} else {
					model.didSelectCommitFile(model.selectedCommitFiles.last?.id)
				}
			}
		}
	}

	@Test
	func historyPreviewsOnlyTheLastFileAfterRepeatedSelection() async throws {
		let workspace = makeRepositoryWorkspace()
		defer { workspace.onDisappear() }
		let model = workspace.historyViewModel
		let files = CommitDiffFileParser.parse(
			["First", "Second", "Third"].map { name in
				"""
				diff --git a/\(name) b/\(name)
				--- a/\(name)
				+++ b/\(name)
				@@ -1 +1 @@
				-old
				+\(name)
				"""
			}.joined(separator: "\n"))
		try #require(files.count == 3)
		model.selectedCommitFiles = files
		model.selectedCommitFileID = files[0].id
		for file in files.dropFirst() {
			model.didSelectCommitFile(file.id)
			#expect(model.selectedCommitFileID == file.id)
			#expect(model.previewedCommitFile == files[0])
		}
		let deadline = ContinuousClock.now.advanced(by: .seconds(2))
		while model.previewedCommitFile != files[2], ContinuousClock.now < deadline {
			try await Task.sleep(for: .milliseconds(10))
		}
		#expect(model.previewedCommitFile == files[2])
		model.didSelectCommitFile(files[1].id)
		model.reset()
		#expect(model.previewedCommitFile == nil)
	}

	@Test
	func stagingCommandsFollowTheSelectionAndVisibleSection() async {
		let workspace = makeRepositoryWorkspace()
		defer { workspace.onDisappear() }
		workspace.viewModel.navigation.selectSidebarItem(.section(.changes))
		let change = WorkingTreeChange(
			path: "Sources/Change.swift", previousPath: nil, indexState: .modified,
			workingTreeState: .modified)
		workspace.changesViewModel.apply(makeSnapshot(changes: [change]))
		await workspace.changesViewModel.didSelectChanges([.unstaged(change.id)])
		#expect(workspace.focusedActionsViewModel.focusedActions.stageSelectedChanges != nil)
		#expect(workspace.focusedActionsViewModel.focusedActions.unstageSelectedChanges == nil)
		await confirmation("Change selection updates staging commands") { changed in
			withObservationTracking {
				_ = workspace.focusedActionsViewModel.focusedActions
			} onChange: {
				changed()
			}
			await workspace.changesViewModel.didSelectChanges([.staged(change.id)])
		}
		#expect(workspace.focusedActionsViewModel.focusedActions.stageSelectedChanges == nil)
		#expect(workspace.focusedActionsViewModel.focusedActions.unstageSelectedChanges != nil)
		workspace.viewModel.navigation.selectSidebarItem(.section(.history))
		#expect(workspace.focusedActionsViewModel.focusedActions.stageSelectedChanges == nil)
		#expect(workspace.focusedActionsViewModel.focusedActions.unstageSelectedChanges == nil)
		#expect(workspace.focusedActionsViewModel.focusedActions.stageAllChanges == nil)
		#expect(workspace.focusedActionsViewModel.focusedActions.unstageAllChanges == nil)
	}

	@Test
	func testFocusedActionsObserveBranchSelection() async {
		let branch = GitBranch(
			name: "feature/observation", shortHash: "1234567", upstream: nil, isCurrent: false)
		let workspace = makeRepositoryWorkspace()
		workspace.referencesViewModel.apply(makeSnapshot(branches: [branch]))
		workspace.historyViewModel.apply(
			makeSnapshot(commits: [
				.init(
					hash: branch.hash, shortHash: branch.shortHash, parentHashes: [], author: "Pluminon",
					date: .distantPast, references: [], subject: "Branch tip", body: "")
			]))
		workspace.viewModel.navigation.selectSidebarItem(.branch(id: branch.id))
		workspace.referencesViewModel.selectedBranchID = nil
		#expect(workspace.focusedActionsViewModel.focusedActions.renameSelectedBranch == nil)

		await confirmation("Branch selection updates focused actions") { changed in
			withObservationTracking {
				_ = workspace.focusedActionsViewModel.focusedActions
			} onChange: {
				changed()
			}
			workspace.referencesViewModel.selectedBranchID = branch.id
		}

		#expect(workspace.focusedActionsViewModel.focusedActions.renameSelectedBranch != nil)
	}

	@Test
	func testFocusedActionsObserveRemoteSelection() async {
		let remote = GitRemote(name: "origin", fetchURL: nil, pushURL: nil)
		let workspace = makeRepositoryWorkspace()
		workspace.remotesViewModel.apply(makeSnapshot(remotes: [remote]))
		workspace.viewModel.navigation.selectSidebarItem(.section(.remotes))
		workspace.remotesViewModel.selectedRemoteID = nil
		#expect(workspace.focusedActionsViewModel.focusedActions.editSelectedRemote == nil)

		await confirmation("Remote selection updates focused actions") { changed in
			withObservationTracking {
				_ = workspace.focusedActionsViewModel.focusedActions
			} onChange: {
				changed()
			}
			workspace.remotesViewModel.selectedRemoteID = remote.id
		}

		#expect(workspace.focusedActionsViewModel.focusedActions.editSelectedRemote != nil)
	}

	@Test
	func testFocusedActionsObserveCommitSelection() async throws {
		let commit = GitCommit(
			hash: "1234567890abcdef", shortHash: "1234567", parentHashes: [], author: "Pluminon",
			date: .distantPast, references: [], subject: "Observe commit selection", body: ""
		)
		let workspace = makeRepositoryWorkspace()
		defer { workspace.onDisappear() }
		workspace.historyViewModel.apply(makeSnapshot(commits: [commit]))
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: .seconds(2))
		while workspace.historyViewModel.commitGraphItems.isEmpty, clock.now < deadline {
			try await Task.sleep(for: .milliseconds(10))
		}
		try #require(workspace.historyViewModel.commitGraphItems.count == 1)
		workspace.viewModel.navigation.selectSidebarItem(.section(.history))
		workspace.historyViewModel.selectedCommitID = nil
		#expect(workspace.focusedActionsViewModel.focusedActions.cherryPickSelectedCommit == nil)

		await confirmation("Commit selection updates focused actions") { changed in
			withObservationTracking {
				_ = workspace.focusedActionsViewModel.focusedActions
			} onChange: {
				changed()
			}
			workspace.historyViewModel.selectedCommitID = commit.id
		}

		#expect(workspace.focusedActionsViewModel.focusedActions.cherryPickSelectedCommit != nil)
	}

	@Test
	func testFocusedActionsObserveConflictState() async {
		let conflict = GitConflict(
			path: "Conflict.swift", kind: .bothModified, hasBase: true, hasOurs: true, hasTheirs: true)
		let workspace = makeRepositoryWorkspace()
		#expect(workspace.focusedActionsViewModel.focusedActions.viewConflicts == nil)

		await confirmation("Repository conflicts update focused actions") { changed in
			withObservationTracking {
				_ = workspace.focusedActionsViewModel.focusedActions
			} onChange: {
				changed()
			}
			workspace.operationViewModel.apply(
				makeSnapshot(
					operationState: RepositoryOperationState(head: .attached, conflicts: [conflict]))
			)
		}

		#expect(workspace.focusedActionsViewModel.focusedActions.viewConflicts != nil)
	}

	private func makeSnapshot(
		changes: [WorkingTreeChange] = [],
		commits: [GitCommit] = [],
		branches: [GitBranch] = [],
		remotes: [GitRemote] = [],
		operationState: RepositoryOperationState = .normal
	) -> RepositorySnapshot {
		RepositorySnapshot(
			changes: changes, amendChanges: [], commits: commits, branches: branches, remotes: remotes,
			operationState: operationState, tags: [], stashes: [], fileTree: []
		)
	}
}
