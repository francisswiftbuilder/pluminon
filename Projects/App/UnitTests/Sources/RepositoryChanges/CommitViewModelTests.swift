import Foundation
import SharedGitErrorInterface
import SharedRepositoryStateInterface
import Testing

@testable import FeatureRepositoryCommit

@MainActor
struct CommitViewModelTests {
	private actor SnapshotGate {
		private(set) var requestCount = 0
		private var continuations: [Int: CheckedContinuation<RepositorySnapshot, Error>] = [:]

		func load() async throws -> RepositorySnapshot {
			let index = requestCount
			requestCount += 1
			return try await withCheckedThrowingContinuation {
				continuations[index] = $0
			}
		}

		func resume(_ index: Int, returning snapshot: RepositorySnapshot) {
			continuations.removeValue(forKey: index)?.resume(returning: snapshot)
		}
		func fail(_ index: Int) {
			continuations.removeValue(forKey: index)?.resume(
				throwing: GitRepositoryError.commandFailed("Old repository failed"))
		}
	}

	@Test(arguments: [false, true])
	func repositoryChangeRejectsOldCommitResultsAndErrors(fails: Bool) async throws {
		let gate = SnapshotGate()
		var repositoryURL = URL(fileURLWithPath: "/first")
		var published = 0
		var errors: [String] = []
		var useCase = ChangesUseCaseStub()
		useCase.commitOperation = { _, _, _, _ in try await gate.load() }
		let model = makeViewModel(
			changesUseCase: useCase, repositoryURL: { repositoryURL },
			didProduceSnapshot: { _ in published += 1 }, didReceiveError: { errors.append($0) })
		defer { model.onDisappear() }
		let snapshot = makeSnapshot(
			changes: [
				.init(
					path: "Value.swift", previousPath: nil, indexState: .modified,
					workingTreeState: .unchanged)
			],
			commits: [])
		model.apply(snapshot)
		model.subject = "Keep this draft"
		model.didRequestCommit()
		try await waitUntil { await gate.requestCount == 1 }
		repositoryURL = URL(fileURLWithPath: "/second")
		if fails { await gate.fail(0) } else { await gate.resume(0, returning: snapshot) }
		try await waitUntil { !model.isLoading }
		#expect(published == 0)
		#expect(errors.isEmpty)
		#expect(model.subject == "Keep this draft")
	}

	@Test
	func testSnapshotAvailabilityUpdatesCommitActions() {
		let viewModel = makeViewModel()
		viewModel.subject = "Commit staged changes"

		viewModel.apply(
			makeSnapshot(
				changes: [
					WorkingTreeChange(
						path: "Sources/App.swift",
						previousPath: nil,
						indexState: .modified,
						workingTreeState: .unchanged
					)
				],
				commits: [makeCommit()]
			)
		)

		#expect(viewModel.hasStagedChanges)
		#expect(viewModel.hasCommits)
		#expect(viewModel.canCommit)
		#expect(viewModel.canAmendCommit)

		viewModel.apply(
			makeSnapshot(
				changes: [],
				commits: [makeCommit()],
				operationState: .detachedHead
			)
		)

		#expect(!(viewModel.hasStagedChanges))
		#expect(viewModel.isDetached)
		#expect(!(viewModel.canCommit))
		#expect(!(viewModel.canAmendCommit))
	}

	@Test
	func testCommitImmediatelyBlocksRepeatedSubmission() async throws {
		let gate = SnapshotGate()
		let viewModel = makeViewModel(
			changesUseCase: ChangesUseCaseStub(commitOperation: { _, _, _, _ in
				try await gate.load()
			})
		)
		defer { viewModel.onDisappear() }
		prepareCommit(viewModel)

		viewModel.didRequestCommit()
		#expect(viewModel.isLoading)
		#expect(!(viewModel.canCommit))
		viewModel.didRequestCommit()

		try await waitUntil { await gate.requestCount >= 1 }
		try await Task.sleep(for: .milliseconds(50))
		let requestCount = await gate.requestCount
		#expect(requestCount == 1)
		for index in 0..<requestCount {
			await gate.resume(index, returning: makeSnapshot(changes: [], commits: [makeCommit()]))
		}
	}

	@Test
	func testCancelledCommitDoesNotEraseNewDraft() async throws {
		let gate = SnapshotGate()
		let viewModel = makeViewModel(
			changesUseCase: ChangesUseCaseStub(commitOperation: { _, _, _, _ in
				try await gate.load()
			})
		)
		prepareCommit(viewModel)
		viewModel.didRequestCommit()
		try await waitUntil { await gate.requestCount == 1 }

		viewModel.onDisappear()
		viewModel.subject = "New draft"
		viewModel.body = "Keep this description"
		await gate.resume(0, returning: makeSnapshot(changes: [], commits: [makeCommit()]))
		try await Task.sleep(for: .milliseconds(50))

		#expect(viewModel.subject == "New draft")
		#expect(viewModel.body == "Keep this description")
		#expect(!(viewModel.isLoading))
	}

	@Test
	func testOldCommitDoesNotFinishNewerLoadingState() async throws {
		try await confirmation("Current commit completed") { completed in
			let gate = SnapshotGate()
			let viewModel = makeViewModel(
				changesUseCase: ChangesUseCaseStub(commitOperation: { _, _, _, _ in
					try await gate.load()
				}),
				didProduceSnapshot: { _ in completed() }
			)
			prepareCommit(viewModel)
			viewModel.didRequestCommit()
			try await waitUntil { await gate.requestCount == 1 }
			viewModel.onDisappear()
			viewModel.subject = "Second commit"
			viewModel.didRequestCommit()
			try await waitUntil { await gate.requestCount == 2 }
			let snapshot = makeSnapshot(changes: [], commits: [makeCommit()])
			await gate.resume(0, returning: snapshot)
			try await Task.sleep(for: .milliseconds(50))

			#expect(viewModel.isLoading)
			#expect(viewModel.subject == "Second commit")
			await gate.resume(1, returning: snapshot)
			try await waitUntil { !viewModel.isLoading }
			#expect(!(viewModel.isLoading))
			#expect(viewModel.subject == "")

		}
	}

	@Test
	func testSuccessfulCommitPreservesDraftEditedWhileRunning() async throws {
		try await confirmation("Commit completed") { completed in
			let gate = SnapshotGate()
			let viewModel = makeViewModel(
				changesUseCase: ChangesUseCaseStub(commitOperation: { _, _, _, _ in
					try await gate.load()
				}),
				didProduceSnapshot: { _ in completed() }
			)
			prepareCommit(viewModel)
			viewModel.didRequestCommit()
			try await waitUntil { await gate.requestCount == 1 }
			viewModel.subject = "Next commit"
			viewModel.body = "Next description"

			await gate.resume(0, returning: makeSnapshot(changes: [], commits: [makeCommit()]))
			try await waitUntil { !viewModel.isLoading }

			#expect(viewModel.subject == "Next commit")
			#expect(viewModel.body == "Next description")

		}
	}

	@Test
	func aSuccessfulCommitClearsTheDraftEvenWhenRefreshFails() async throws {
		var errors: [String] = []
		let viewModel = makeViewModel(
			contentUseCase: ChangesContentUseCaseStub(snapshotOperation: { _ in
				throw GitRepositoryError.commandFailed("Refresh failed")
			}),
			changesUseCase: ChangesUseCaseStub(commitRefreshFailure: "Commit succeeded. Refresh failed."),
			didReceiveError: { errors.append($0) })
		prepareCommit(viewModel)
		viewModel.didRequestCommit()
		try await waitUntil { !viewModel.isLoading }
		#expect(viewModel.subject.isEmpty)
		#expect(!viewModel.canCommit)
		#expect(errors.isEmpty)
		#expect(viewModel.refreshWarning?.contains("Commit succeeded") == true)
		viewModel.apply(makeSnapshot(changes: [], commits: [makeCommit()]))
		#expect(viewModel.refreshWarning == nil)
	}

	@Test
	func testFailedCommitPreservesDraftAndAllowsRetry() async throws {
		try await confirmation("Repository state restored") { recovered in
			try await confirmation("Commit error reported") { receivedError in
				let snapshot = makeSnapshot(changes: [], commits: [])
				let viewModel = makeViewModel(
					contentUseCase: ChangesContentUseCaseStub(snapshotOperation: { _ in snapshot }),
					changesUseCase: ChangesUseCaseStub(commitOperation: { _, _, _, _ in
						throw GitRepositoryError.commandFailed("Set your commit identity")
					}),
					didProduceSnapshot: { _ in recovered() },
					didReceiveError: { message in
						#expect(message.contains("Set your commit identity"))
						receivedError()
					}
				)
				prepareCommit(viewModel)
				viewModel.body = "Description"

				viewModel.didRequestCommit()
				try await waitUntil { !viewModel.isLoading }

				#expect(viewModel.subject == "Commit staged changes")
				#expect(viewModel.body == "Description")
				#expect(!(viewModel.isLoading))
				#expect(viewModel.canCommit)

			}
		}
	}

	@Test
	func testCannotAmendBeforeFirstCommit() async throws {
		try await confirmation("Amend is unavailable without a commit", expectedCount: 0) { amended in
			let snapshot = makeSnapshot(changes: [], commits: [])
			let viewModel = makeViewModel(
				changesUseCase: ChangesUseCaseStub(amendOperation: { _ in
					amended()
					return snapshot
				})
			)
			prepareCommit(viewModel)

			viewModel.didRequestAmendWithoutEditingMessage()

			try await Task.sleep(for: .milliseconds(100))

		}
	}

	@Test
	func switchingToAnotherBranchDisarmsAmendEvenAtTheSameCommit() {
		let model = makeViewModel()
		let commit = makeCommit()
		model.apply(makeSnapshot(changes: [], commits: [commit]))
		model.didSetAmendingCommit(true)
		#expect(model.isAmendingCommit)
		#expect(model.canCommit)
		model.subject = "Keep this edited draft"

		model.apply(makeSnapshot(changes: [], commits: [commit], branchName: "topic"))

		#expect(!model.isAmendingCommit)
		#expect(!model.canCommit)
		#expect(model.subject.isEmpty)
		model.apply(makeSnapshot(changes: [], commits: [commit]))
		model.didSetAmendingCommit(true)
		#expect(model.subject == "Keep this edited draft")
	}

	@Test
	func amendAndRegularDraftsAreIndependent() {
		let model = makeViewModel()
		model.apply(makeSnapshot(changes: [], commits: [makeCommit()]))
		model.subject = "New work"
		model.body = "New description"
		model.didSetAmendingCommit(true)
		#expect(model.subject == "Current commit")
		#expect(model.body.isEmpty)
		model.body = "Amended description"
		model.didSetAmendingCommit(false)
		#expect(model.subject == "New work")
		#expect(model.body == "New description")
		model.didSetAmendingCommit(true)
		#expect(model.body == "Amended description")
	}

	@Test
	func conflictsBlockCommitEvenWithStagedFiles() {
		let model = makeViewModel()
		model.subject = "Resolve"
		model.apply(
			makeSnapshot(
				changes: [
					.init(
						path: "file", previousPath: nil, indexState: .modified, workingTreeState: .unchanged)
				], commits: [makeCommit()], operationState: .conflicted))
		#expect(!model.canCommit)
		#expect(model.commitDisabledReason == "Resolve 1 conflict first")
	}

	private func prepareCommit(_ viewModel: CommitViewModel) {
		viewModel.subject = "Commit staged changes"
		viewModel.apply(
			makeSnapshot(
				changes: [
					WorkingTreeChange(
						path: "README.md",
						previousPath: nil,
						indexState: .modified,
						workingTreeState: .unchanged
					)
				],
				commits: []
			)
		)
	}

	private func waitUntil(_ condition: () async -> Bool) async throws {
		let clock = ContinuousClock()
		let deadline = clock.now.advanced(by: .seconds(2))
		while await !condition() {
			guard clock.now < deadline else {
				Issue.record("Timed out waiting for commit request")
				throw CancellationError()
			}
			try await Task.sleep(for: .milliseconds(10))
		}
	}

	private func makeViewModel(
		contentUseCase: ChangesContentUseCaseStub = ChangesContentUseCaseStub(),
		changesUseCase: ChangesUseCaseStub = ChangesUseCaseStub(),
		repositoryURL: @escaping @MainActor () -> URL? = { URL(fileURLWithPath: "/tmp/Pluminon") },
		didProduceSnapshot: @escaping @MainActor (RepositorySnapshot) -> Void = { _ in },
		didReceiveError: @escaping @MainActor (String) -> Void = { _ in }
	) -> CommitViewModel {
		CommitViewModel(
			dependencies: CommitViewModel.Dependencies(
				contentUseCase: contentUseCase,
				changesUseCase: changesUseCase,
				repositoryURL: repositoryURL
			),
			actions: CommitViewModel.Actions(
				didProduceSnapshot: didProduceSnapshot,
				didReceiveError: didReceiveError,
				didChangeAmendingCommit: { _ in }
			)
		)
	}

	private func makeSnapshot(
		changes: [WorkingTreeChange],
		commits: [GitCommit],
		operationState: RepositoryOperationState = .normal,
		branchName: String = "main"
	) -> RepositorySnapshot {
		RepositorySnapshot(
			changes: changes,
			amendChanges: [],
			commits: commits,
			branches: commits.prefix(1).map {
				GitBranch(
					name: branchName, shortHash: $0.shortHash, hash: $0.hash, upstream: nil, isCurrent: true)
			},
			remotes: [],
			operationState: operationState,
			tags: [],
			stashes: [],
			fileTree: []
		)
	}

	private func makeCommit() -> GitCommit {
		GitCommit(
			hash: "abcdefabcdefabcdefabcdefabcdefabcdefabcd",
			shortHash: "abcdefa",
			parentHashes: [],
			author: "Pluminon",
			date: .distantPast,
			references: ["HEAD"],
			subject: "Current commit",
			body: ""
		)
	}
}
