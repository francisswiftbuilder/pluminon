import FeatureRepositoryCommitInterface
import Foundation
import Observation
import SharedRepositoryStateInterface

@MainActor
@Observable
public final class CommitViewModel {
	public typealias Actions = CommitActions

	public typealias Dependencies = CommitDependencies

	var subject = ""
	var body = ""
	public private(set) var isAmendingCommit = false
	public private(set) var isLoading = false
	private var availability = CommitAvailability.empty

	private let dependencies: Dependencies
	private let actions: Actions
	private var commits: [GitCommit] = []
	private var currentBranch: GitBranch?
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

	deinit {
		mutationTask?.cancel()
	}

	var hasStagedChanges: Bool {
		availability.hasStagedChanges
	}

	public var isMutating: Bool {
		isLoading || dependencies.planningActions?.isCommitting() == true
	}

	var hasCommits: Bool {
		availability.hasCommits
	}

	var isDetached: Bool {
		availability.isDetached
	}

	var canCommit: Bool {
		!subject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
			&& (isAmendingCommit || hasStagedChanges)
			&& !isDetached
			&& !isLoading
	}

	var canAmendCommit: Bool {
		currentBranch != nil && !isDetached && !isLoading
	}

	public func apply(_ snapshot: RepositorySnapshot) {
		dependencies.planningActions?.apply(snapshot)
		let branch = snapshot.operationState.isIdle ? snapshot.branches.first(where: \.isCurrent) : nil
		if isAmendingCommit,
			branch?.name != currentBranch?.name || branch?.hash != currentBranch?.hash
		{
			setAmendingCommit(false)
		}
		currentBranch = branch
		let nextAvailability = CommitAvailability(
			hasStagedChanges: snapshot.changes.contains(where: \.isStaged),
			hasCommits: branch != nil || !snapshot.commits.isEmpty,
			isDetached: snapshot.operationState.isDetached
		)
		if availability != nextAvailability {
			availability = nextAvailability
		}
		commits = snapshot.commits
	}

	public func reset() {
		onDisappear()
		subject = ""
		body = ""
		commits = []
		currentBranch = nil
		availability = .empty
		setAmendingCommit(false)
	}

	public func onDisappear() {
		dependencies.planningActions?.onDisappear()
		mutationTask?.cancel()
		mutationTask = nil
		activeMutationRequestID = nil
		isLoading = false
	}

	func didRequestCommit() {
		guard let repositoryURL = dependencies.repositoryURL(), canCommit else { return }
		let submittedSubject = subject
		let submittedBody = body
		let subject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
		let trimmedBody = body.trimmingCharacters(in: .newlines)
		let body =
			trimmedBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
			? ""
			: trimmedBody
		let branch = isAmendingCommit ? currentBranch : nil
		let changesUseCase = dependencies.changesUseCase
		requestMutation {
			try await changesUseCase.commit(
				subject: subject,
				body: body,
				amending: branch,
				at: repositoryURL
			)
		} didSucceed: { [weak self] in
			guard let self else { return }
			if self.subject == submittedSubject, self.body == submittedBody {
				self.subject = ""
				self.body = ""
			}
			self.setAmendingCommit(false)
		}
	}

	func didRequestAmendWithoutEditingMessage() {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let currentBranch,
			hasStagedChanges,
			canAmendCommit
		else { return }
		let changesUseCase = dependencies.changesUseCase
		requestMutation {
			try await changesUseCase.amendWithoutEditingMessage(
				expecting: currentBranch,
				at: repositoryURL
			)
		}
	}

	func didSetAmendingCommit(_ isAmending: Bool) {
		guard !isAmending || canAmendCommit else { return }
		setAmendingCommit(isAmending)
		if isAmending, subject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
			subject = currentCommit?.subject ?? ""
		}
		if isAmending, body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
			body = currentCommit?.body ?? ""
		}
	}

	private var currentCommit: GitCommit? {
		commits.first { $0.hash == currentBranch?.hash }
	}

	private func setAmendingCommit(_ isAmending: Bool) {
		guard isAmendingCommit != isAmending else { return }
		isAmendingCommit = isAmending
		actions.didChangeAmendingCommit(isAmending)
	}

	private func requestMutation(
		_ operation: @escaping @MainActor () async throws -> RepositorySnapshot,
		didSucceed: @escaping @MainActor () -> Void = {}
	) {
		guard !isLoading, let expectedRepositoryURL = dependencies.repositoryURL() else { return }
		mutationTask?.cancel()
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				try Task.checkCancellation()
				let snapshot = try await operation()
				try Task.checkCancellation()
				guard let self, !Task.isCancelled, self.activeMutationRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				didSucceed()
				actions.didProduceSnapshot(snapshot)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, self.activeMutationRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else {
					return
				}
				actions.didReceiveError(error.localizedDescription)
				if let snapshot = try? await dependencies.contentUseCase.loadSnapshot(
					at: expectedRepositoryURL
				) {
					guard !Task.isCancelled, activeMutationRequestID == requestID,
						dependencies.repositoryURL() == expectedRepositoryURL
					else { return }
					actions.didProduceSnapshot(snapshot)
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
}
