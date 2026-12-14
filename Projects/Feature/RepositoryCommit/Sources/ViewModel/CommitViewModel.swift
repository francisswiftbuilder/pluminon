import FeatureRepositoryCommitInterface
import Foundation
import Observation
import SharedRepositoryStateInterface

@MainActor
@Observable
public final class CommitViewModel {
	public typealias Actions = CommitActions

	public typealias Dependencies = CommitDependencies

	private struct Draft {
		let subject: String
		let body: String
	}

	private var regularDraft: Draft?
	private var amendDrafts: [String: Draft] = [:]
	public private(set) var refreshWarning: String?
	var subject = ""
	var body = ""
	public private(set) var isAmendingCommit = false
	public private(set) var isLoading = false
	private var availability = CommitAvailability.empty

	private let dependencies: Dependencies
	private let actions: Actions
	private var commits: [GitCommit] = []
	private var currentBranch: GitBranch?
	private var commitReview: RepositorySnapshot.CommitReview?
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

	var commitDisabledReason: String? {
		if isLoading { return "Updating repository…" }
		if refreshWarning != nil { return "Refresh the repository before committing again." }
		if availability.conflictCount > 0 {
			return availability.conflictCount == 1
				? "Resolve 1 conflict first" : "Resolve \(availability.conflictCount) conflicts first"
		}
		if isDetached { return "Switch to a branch to commit" }
		if !isAmendingCommit && !hasStagedChanges { return "Stage files to commit" }
		if subject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
			return "Enter a commit summary"
		}
		return nil
	}

	var canCommit: Bool { commitDisabledReason == nil }

	var amendTarget: String? {
		guard isAmendingCommit, let currentBranch else { return nil }
		return [currentBranch.shortHash, currentCommit?.subject].compactMap { $0 }.joined(
			separator: " · ")
	}

	var canAmendCommit: Bool {
		currentBranch != nil && availability.conflictCount == 0 && !isDetached && !isLoading
	}

	public func apply(_ snapshot: RepositorySnapshot) {
		refreshWarning = nil
		dependencies.planningActions?.apply(snapshot)
		let branch = snapshot.operationState.isIdle ? snapshot.branches.first(where: \.isCurrent) : nil
		if isAmendingCommit,
			branch?.name != currentBranch?.name || branch?.hash != currentBranch?.hash
		{
			setAmendingCommit(false)
		}
		currentBranch = branch
		commitReview = snapshot.commitReview
		var conflicts = Set(snapshot.operationState.conflicts.map(\.path))
		for change in snapshot.changes
		where change.indexState == .unmerged || change.workingTreeState == .unmerged {
			conflicts.insert(change.path)
		}
		let nextAvailability = CommitAvailability(
			hasStagedChanges: snapshot.changes.contains { $0.isStaged && !conflicts.contains($0.path) },
			conflictCount: conflicts.count,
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
		setAmendingCommit(false)
		regularDraft = nil
		amendDrafts.removeAll()
		refreshWarning = nil
		subject = ""
		body = ""
		commits = []
		currentBranch = nil
		commitReview = nil
		availability = .empty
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
		let review = commitReview
		let changesUseCase = dependencies.changesUseCase
		requestMutation {
			try await changesUseCase.commit(
				subject: subject,
				body: body,
				amending: branch,
				review: review,
				at: repositoryURL
			)
		} didSucceed: { [weak self] in
			guard let self else { return }
			if let branch {
				guard self.isAmendingCommit, self.currentBranch?.hash == branch.hash else { return }
				self.setAmendingCommit(false)
				self.amendDrafts[branch.hash] = nil
			} else if self.subject == submittedSubject, self.body == submittedBody {
				self.subject = ""
				self.body = ""
			}
		}
	}

	func didRequestAmendWithoutEditingMessage() {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let currentBranch,
			hasStagedChanges,
			canAmendCommit
		else { return }
		let review = commitReview
		let changesUseCase = dependencies.changesUseCase
		requestMutation {
			try await changesUseCase.amendWithoutEditingMessage(
				expecting: currentBranch,
				review: review,
				at: repositoryURL
			)
		}
	}

	func didSetAmendingCommit(_ isAmending: Bool) {
		guard !isAmending || canAmendCommit else { return }
		setAmendingCommit(isAmending)
	}

	private var currentCommit: GitCommit? {
		commits.first { $0.hash == currentBranch?.hash }
	}

	private func setAmendingCommit(_ isAmending: Bool) {
		guard isAmendingCommit != isAmending else { return }
		if isAmending, let currentBranch {
			regularDraft = Draft(subject: subject, body: body)
			let draft = amendDrafts[currentBranch.hash]
			subject = draft?.subject ?? currentCommit?.subject ?? ""
			body = draft?.body ?? currentCommit?.body ?? ""
		} else if let regularDraft {
			if let currentBranch {
				amendDrafts[currentBranch.hash] = Draft(subject: subject, body: body)
			}
			subject = regularDraft.subject
			body = regularDraft.body
			self.regularDraft = nil
		}
		isAmendingCommit = isAmending
		actions.didChangeAmendingCommit(isAmending)
	}

	private func requestMutation(
		_ operation: @escaping @MainActor () async throws -> RepositoryReferenceMutationResult,
		didSucceed: @escaping @MainActor () -> Void = {}
	) {
		guard !isLoading, let expectedRepositoryURL = dependencies.repositoryURL() else { return }
		mutationTask?.cancel()
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				try Task.checkCancellation()
				let result = try await operation()
				try Task.checkCancellation()
				guard let self, !Task.isCancelled, self.activeMutationRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				didSucceed()
				if let snapshot = result.snapshot {
					actions.didProduceSnapshot(snapshot)
				} else {
					setAmendingCommit(false)
					availability = .empty
					currentBranch = nil
					commitReview = nil
					do {
						let snapshot = try await dependencies.contentUseCase.loadSnapshot(
							at: expectedRepositoryURL)
						guard !Task.isCancelled, activeMutationRequestID == requestID,
							dependencies.repositoryURL() == expectedRepositoryURL
						else { return }
						actions.didProduceSnapshot(snapshot)
					} catch {
						guard !Task.isCancelled, activeMutationRequestID == requestID,
							dependencies.repositoryURL() == expectedRepositoryURL
						else { return }
						refreshWarning = "Commit succeeded. Refresh failed. " + error.localizedDescription
						return
					}
				}
				if result.snapshot != nil, let message = result.message { actions.didReceiveError(message) }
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
