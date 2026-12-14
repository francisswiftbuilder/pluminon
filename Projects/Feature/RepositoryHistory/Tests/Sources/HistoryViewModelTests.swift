import AppKit
import CoreRepositoryDiffInterface
import Foundation
import SharedGitDiffInterface
import SharedGitErrorInterface
import SharedRepositoryStateInterface
import SwiftUI
import Testing

@testable import FeatureRepositoryHistory

@MainActor
struct HistoryViewModelTests {
	private actor DiffGate {
		private(set) var count = 0
		private var pending: [Int: CheckedContinuation<String, Error>] = [:]
		func read() async throws -> String {
			let id = count
			count += 1
			return try await withCheckedThrowingContinuation { pending[id] = $0 }
		}
		func fail(_ id: Int, message: String) {
			pending.removeValue(forKey: id)?.resume(throwing: GitRepositoryError.commandFailed(message))
		}
	}

	@Test
	func aCancelledCommitDiffDoesNotPublishAnOutdatedError() async throws {
		let gate = DiffGate()
		let useCase = HistoryChangesUseCaseStub(commitDiffOperation: { _ in try await gate.read() })
		var errors: [String] = []
		let model = makeViewModel(useCase: useCase, didReceiveError: { errors.append($0) })
		defer { model.onDisappear() }
		let commits = [makeCommit(index: 0), makeCommit(index: 1)]
		model.apply(makeSnapshot(commits: commits))
		try await waitUntil { await gate.count == 1 }
		await model.didSelectCommit(commits[1].id)
		try await waitUntil { await gate.count == 2 }
		await gate.fail(0, message: "Outdated error")
		try await Task.sleep(for: .milliseconds(50))
		#expect(errors.isEmpty)
		await gate.fail(1, message: "Current error")
		try await waitUntil { !model.isLoadingCommitDiff }
		#expect(errors.count == 1)
		#expect(errors.first?.contains("Current error") == true)
	}

	@Test
	func filteredParentsDoNotAccumulateGraphLanes() throws {
		let commits = (0..<2000).map { index in
			GitCommit(
				hash: "\(index)", shortHash: "\(index)", parentHashes: ["hidden-\(index)"],
				author: "Pluminon", date: .distantPast, references: [], subject: "Visible", body: "")
		}
		let items = try CommitGraphLayoutBuilder.buildCancellable(commits: commits)
		#expect(items.count == commits.count)
		#expect(items.allSatisfy { $0.lane == 0 && $0.bottomColumns.isEmpty })
	}

	@Test
	func testCommitGraphLayoutIsBuiltOffTheMainActor() async throws {
		let viewModel = makeViewModel()
		let commits = [makeCommit(index: 0), makeCommit(index: 1)]

		viewModel.apply(makeSnapshot(commits: commits))

		#expect(viewModel.commitGraphItems.isEmpty)
		try await waitUntil { viewModel.commitGraphItems.isEmpty == false }
		#expect(viewModel.commitGraphItems.map(\.commit) == commits)
		#expect(viewModel.displayedCommitGraphItems.map(\.commit) == commits)
	}

	@Test
	func aTagCanFocusItsCommitWhileTheGraphIsBeingBuilt() async throws {
		let viewModel = makeViewModel()
		let target = makeCommit(index: 1, subject: "Tagged commit")
		let tag = GitTag(
			name: "v1.0.0", shortHash: target.shortHash, targetHash: target.hash,
			date: nil, subject: target.subject)
		viewModel.apply(makeSnapshot(commits: [makeCommit(index: 0), target]))

		#expect(viewModel.commitGraphItems.isEmpty)
		#expect(viewModel.focusCommit(for: tag))
		#expect(viewModel.selectedCommit?.id == target.id)
		#expect(viewModel.historyFocusRequest == nil)

		try await waitUntil { viewModel.displayedCommitGraphItems.contains { $0.id == target.id } }
		#expect(viewModel.historyFocusRequest?.commitID == target.id)
		#expect(viewModel.selectedCommitID == target.id)
	}

	@Test
	func aSidebarReferenceRevealsItsCommitAfterAHistorySearch() async throws {
		let viewModel = makeViewModel()
		let matching = makeCommit(index: 0, subject: "Update the release notes")
		let target = makeCommit(index: 1, subject: "Fix branch navigation")
		let branch = GitRemoteBranch(
			name: "navigation", fullName: "origin/navigation", remoteName: "origin",
			shortHash: target.shortHash, hash: target.hash)
		viewModel.apply(makeSnapshot(commits: [matching, target]))
		try await waitUntil { viewModel.displayedCommitGraphItems.count == 2 }
		viewModel.didChangeSearchText("release")
		try await waitUntil { viewModel.displayedCommitGraphItems.map(\.commit) == [matching] }

		#expect(viewModel.focusCommit(for: branch))

		#expect(viewModel.searchText.isEmpty)
		#expect(viewModel.displayedCommitGraphItems.contains { $0.id == target.id })
		#expect(viewModel.selectedCommitID == target.id)
	}

	@Test
	func testResetDiscardsAPendingCommitGraphLayout() async throws {
		let viewModel = makeViewModel()

		viewModel.apply(makeSnapshot(commits: [makeCommit(index: 0)]))
		viewModel.reset()
		try await Task.sleep(for: .milliseconds(150))

		#expect(viewModel.commitGraphItems.isEmpty)
		#expect(viewModel.displayedCommitGraphItems.isEmpty)
	}

	@Test
	func testSupersededSnapshotNeverRequestsItsCommitDiff() async throws {
		let seed = makeCommit(index: 0)
		let superseded = makeCommit(index: 1)
		let latest = makeCommit(index: 2)
		let useCase = HistoryChangesUseCaseStub()
		let viewModel = makeViewModel(useCase: useCase)

		viewModel.apply(makeSnapshot(commits: [seed]))
		try await waitUntil { viewModel.commitGraphItems.map(\.commit) == [seed] }
		try await waitUntilCallCount(1, commitHash: seed.hash, in: useCase)

		viewModel.apply(makeSnapshot(commits: [superseded]))
		viewModel.apply(makeSnapshot(commits: [latest]))

		try await waitUntil { viewModel.commitGraphItems.map(\.commit) == [latest] }
		try await waitUntilCallCount(1, commitHash: latest.hash, in: useCase)
		let supersededRequestCount = await useCase.callCount(forCommit: superseded.hash)
		#expect(supersededRequestCount == 0)
	}

	@Test
	func testSnapshotArrivingDuringASearchReRunsTheFilter() async throws {
		let viewModel = makeViewModel()
		let matching = makeCommit(index: 1, subject: "Add the release checklist")

		viewModel.apply(makeSnapshot(commits: [makeCommit(index: 0)]))
		try await waitUntil { viewModel.commitGraphItems.isEmpty == false }
		viewModel.didChangeSearchText("release")
		try await waitUntil { viewModel.displayedCommitGraphItems.isEmpty }
		viewModel.apply(makeSnapshot(commits: [matching, makeCommit(index: 0)]))

		try await waitUntil { viewModel.displayedCommitGraphItems.map(\.commit) == [matching] }
		#expect(viewModel.commitGraphItems.count == 2)
		#expect(viewModel.searchText == "release")
	}

	@Test
	func testSearchResultsOfASupersededSnapshotAreDiscarded() async throws {
		let viewModel = makeViewModel()
		let staleMatch = makeCommit(index: 1, subject: "Add the release checklist")
		let freshMatch = makeCommit(index: 2, subject: "Cut the release branch")

		viewModel.apply(makeSnapshot(commits: [staleMatch]))
		try await waitUntil { viewModel.commitGraphItems.isEmpty == false }
		viewModel.didChangeSearchText("release")
		viewModel.apply(makeSnapshot(commits: [freshMatch]))

		try await waitUntil { viewModel.displayedCommitGraphItems.map(\.commit) == [freshMatch] }
		try await Task.sleep(for: .milliseconds(200))
		#expect(viewModel.displayedCommitGraphItems.map(\.commit) == [freshMatch])
	}

	@Test
	func testSelectionIsPreservedByCommitHashAcrossSnapshots() async throws {
		let viewModel = makeViewModel()
		let first = makeCommit(index: 0)
		let second = makeCommit(index: 1)
		let latest = makeCommit(index: 2)

		viewModel.apply(makeSnapshot(commits: [first, second]))
		try await waitUntil { viewModel.commitGraphItems.count == 2 }
		await viewModel.didSelectCommit(second.id)
		viewModel.apply(makeSnapshot(commits: [latest, first, second]))

		try await waitUntil { viewModel.commitGraphItems.count == 3 }
		#expect(viewModel.selectedCommitID == second.id)
	}

	@Test
	func testSearchIsDebouncedBeforeFiltering() async throws {
		let viewModel = makeViewModel()
		let commits = [makeCommit(index: 0), makeCommit(index: 1, subject: "Cut the release")]

		viewModel.apply(makeSnapshot(commits: commits))
		try await waitUntil { viewModel.commitGraphItems.count == 2 }
		viewModel.didChangeSearchText("rel")
		viewModel.didChangeSearchText("release")

		#expect(viewModel.displayedCommitGraphItems.count == 2)
		try await waitUntil { viewModel.displayedCommitGraphItems.map(\.commit) == [commits[1]] }
		#expect(viewModel.visibleSelectedCommit == commits[1])
		viewModel.didChangeSearchText("no matching commit")
		try await waitUntil { viewModel.displayedCommitGraphItems.isEmpty }
		#expect(viewModel.visibleSelectedCommit == nil)
	}

	@Test
	func testRunningLayoutDoesNotRetainViewModel() {
		let commits = (0..<10_000).map { makeCommit(index: $0) }
		weak var weakViewModel: HistoryViewModel?
		autoreleasepool {
			let viewModel = makeViewModel()
			viewModel.apply(makeSnapshot(commits: commits))
			weakViewModel = viewModel
		}

		#expect(weakViewModel == nil)
	}

	@Test
	func testWorkingTreeAvailabilityUpdatesWithoutCommitHistoryChanges() {
		let viewModel = makeViewModel()
		let commits = [makeCommit(index: 0)]
		viewModel.apply(makeSnapshot(commits: commits))

		viewModel.apply(
			makeSnapshot(
				commits: commits,
				changes: [
					WorkingTreeChange(
						path: "Sources/App.swift",
						previousPath: nil,
						indexState: .unchanged,
						workingTreeState: .modified
					)
				]
			)
		)

		#expect(viewModel.hasWorkingTreeChanges)
	}

	private final class LayoutSearchState: DiffSearchState {
		let query = ""
		let isPresented = false
		let currentMatchID: String? = nil
		let currentSourceID: Int? = nil
		func activeRange(for sourceID: Int) -> DiffTextRange? { nil }
		func update(sources: [RepositorySearchSource]) {}
	}

	@Test
	func resizingHistoryKeepsTheSelectedCommitAndSpaceForTheDiff() async throws {
		let model = makeViewModel()
		let commit = makeCommit(index: 1)
		model.apply(makeSnapshot(commits: [commit]))
		try await waitUntil { model.visibleSelectedCommit == commit }
		let controller = NSHostingController(
			rootView: HistoryView(
				diffSearchViewModel: LayoutSearchState(), historyViewModel: model,
				diffPreferences: WorkspaceDiffPreferences(), repositoryName: "Pluminon",
				currentBranchStatus: "main", operationState: .normal, isOperationLoading: false,
				canCheckoutCommit: true, remoteNames: [],
				commitActions: .init(
					cherryPick: { _ in }, revert: { _ in }, createBranch: { _ in },
					checkoutCommit: { _ in }, createTag: { _ in }, reset: { _ in }),
				onDiffOptionsChanged: {}))
		controller.sizingOptions = []
		let window = NSWindow(
			contentRect: .init(x: 0, y: 0, width: 980, height: 540),
			styleMask: [.borderless], backing: .buffered, defer: false)
		window.isReleasedWhenClosed = false
		window.contentViewController = controller
		controller.viewWillAppear()
		controller.viewDidAppear()
		defer {
			controller.viewWillDisappear()
			controller.viewDidDisappear()
			window.close()
			model.onDisappear()
		}
		func split(in view: NSView) -> NSSplitView? {
			if let split = view as? NSSplitView { return split }
			return view.subviews.lazy.compactMap { split(in: $0) }.first
		}
		for (width, count) in [(980.0, 3), (620.0, 2), (980.0, 3)] {
			window.setContentSize(.init(width: width, height: 540))
			try await waitUntil {
				controller.view.layoutSubtreeIfNeeded()
				return split(in: controller.view)?.arrangedSubviews.count == count
			}
			let panes = try #require(split(in: controller.view)?.arrangedSubviews)
			#expect(panes[1].frame.width >= 299)
			#expect(model.visibleSelectedCommit == commit)
		}
	}

	private func makeViewModel(
		useCase: HistoryChangesUseCaseStub = HistoryChangesUseCaseStub(),
		didReceiveError: @escaping @MainActor (String) -> Void = { _ in }
	) -> HistoryViewModel {
		HistoryViewModel(
			dependencies: HistoryViewModel.Dependencies(
				changesUseCase: useCase,
				preferences: WorkspaceDiffPreferences(),
				repositoryURL: { URL(fileURLWithPath: "/tmp/Pluminon") }
			),
			didReceiveError: didReceiveError
		)
	}

	private func makeCommit(index: Int, subject: String = "Commit") -> GitCommit {
		GitCommit(
			hash: String(repeating: "\(index)", count: 12),
			shortHash: String(repeating: "\(index)", count: 7),
			parentHashes: [],
			author: "Pluminon",
			date: .distantPast,
			references: [],
			subject: subject,
			body: ""
		)
	}

	private func makeSnapshot(
		commits: [GitCommit],
		changes: [WorkingTreeChange] = []
	) -> RepositorySnapshot {
		RepositorySnapshot(
			changes: changes,
			amendChanges: [],
			commits: commits,
			branches: [],
			remotes: [],
			operationState: .normal,
			tags: [],
			stashes: [],
			fileTree: []
		)
	}

	private func waitUntilCallCount(
		_ count: Int,
		commitHash: String,
		in useCase: HistoryChangesUseCaseStub,
		timeout: Duration = .seconds(2)
	) async throws {
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: timeout)
		while await useCase.callCount(forCommit: commitHash) < count {
			guard clock.now < deadline else {
				Issue.record("Timed out waiting for diff requests")
				return
			}
			try await Task.sleep(for: .milliseconds(10))
		}
	}

	private func waitUntil(
		timeout: Duration = .seconds(2),
		condition: @escaping @MainActor () async -> Bool
	) async throws {
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: timeout)
		while await !condition() {
			guard clock.now < deadline else {
				Issue.record("Timed out waiting for condition")
				return
			}
			try await Task.sleep(for: .milliseconds(10))
		}
	}
}
