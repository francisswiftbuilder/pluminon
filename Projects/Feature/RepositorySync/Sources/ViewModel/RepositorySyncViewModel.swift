import DomainRepositorySyncInterface
import FeatureRepositorySyncInterface
import Foundation
import OSLog
import Observation
import SharedRepositoryStateInterface

@MainActor
@Observable
public final class RepositorySyncViewModel {
	private static let logger = Logger(
		subsystem: Bundle.main.bundleIdentifier ?? "io.github.francisswiftbuilder.pluminon",
		category: "RepositorySync")

	public typealias Actions = RepositorySyncActions

	public typealias Dependencies = RepositorySyncDependencies

	public enum Activity: Equatable, Sendable {
		case fetchAll
		case fetchRemote(String)
		case pull(String?)
		case push(String?)
		case forcePush(String?)
		case pushTags(String)

		public var statusDescription: String {
			switch self {
			case .fetchAll:
				"Fetching all remotes"
			case .fetchRemote(let remoteName):
				"Fetching \(remoteName)"
			case .pull(let branchName):
				"Pulling \(branchName ?? "current branch")"
			case .push(let branchName):
				"Pushing \(branchName ?? "current branch")"
			case .forcePush(let branchName):
				"Force pushing \(branchName ?? "current branch")"
			case .pushTags(let remoteName):
				"Pushing tags to \(remoteName)"
			}
		}

		public var cancellationLabel: String {
			switch self {
			case .fetchAll, .fetchRemote:
				"Cancel Fetch"
			case .pull:
				"Cancel Pull"
			case .push, .forcePush:
				"Cancel Push"
			case .pushTags:
				"Cancel Tag Push"
			}
		}

	}

	var pendingPullDivergence: RepositoryPullDivergence?
	var pendingConfirmation: RepositorySyncConfirmation?
	public private(set) var activity: Activity?
	private var state = RepositorySyncState.empty

	private let dependencies: Dependencies
	private let actions: Actions
	private var currentBranch: GitBranch?
	private var operationState: RepositoryOperationState = .normal
	@ObservationIgnored private var networkTask: Task<Void, Never>?
	@ObservationIgnored private var automaticFetchTask: Task<Void, Never>?
	private var isAutomaticFetch = false
	public private(set) var isCancelling = false
	private var forcePushContext: (repositoryURL: URL, branch: GitBranch, remotes: [GitRemote])?
	private var activeNetworkRequestID: Int?
	private var networkRequestSequence = 0

	public init(
		dependencies: Dependencies,
		actions: Actions
	) {
		self.dependencies = dependencies
		self.actions = actions
	}

	deinit {
		networkTask?.cancel()
		automaticFetchTask?.cancel()
	}

	public var remotes: [GitRemote] {
		state.remotes
	}

	public var isLoading: Bool {
		activity != nil
	}

	public var isBlockingLocalRefresh: Bool {
		isLoading && !isAutomaticFetch
	}

	var canStartManualOperation: Bool { !isLoading || isAutomaticFetch }
	public var canFetch: Bool { canStartManualOperation && !remotes.isEmpty }
	public var canPull: Bool {
		canStartManualOperation && operationState.isIdle && !operationState.isDetached
			&& currentBranch?.upstream != nil
	}
	public var canPush: Bool { canStartManualOperation && pushAction != .unavailable }
	public var pushRemoteChoices: [String] {
		if case .chooseRemote(let names, _) = pushAction { return names }
		return []
	}

	var pushAction: RepositoryPushAction {
		state.pushAction
	}

	public var pullTitle: String {
		guard let branch = currentBranch, let upstream = branch.upstream else {
			return "Pull Current Branch"
		}
		if let remote = branch.upstreamRemoteName, let name = branch.upstreamBranchName {
			return "Pull from \(remote)/\(name)"
		}
		return "Pull from \(upstream)"
	}

	public func pushTitle(remoteName: String? = nil) -> String {
		guard let branch = currentBranch,
			let target = branch.pushDestination(selected: remoteName, remotes: remotes)
		else { return "Push Current Branch" }
		return "Push to \(target.remote)/\(target.name)"
	}

	var forcePushDestination: String? {
		guard case .forcePush(let selected) = pendingConfirmation, let context = forcePushContext,
			let target = context.branch.pushDestination(selected: selected, remotes: context.remotes)
		else { return nil }
		return "\(target.remote)/\(target.name)"
	}

	var forcePushSummary: String {
		guard case .forcePush(let selected) = pendingConfirmation, let context = forcePushContext,
			let target = context.branch.pushDestination(selected: selected, remotes: context.remotes)
		else { return "Refresh the repository to confirm the push destination." }
		let branch = context.branch
		let remote = context.remotes.first { $0.name == target.remote }
		let tracking =
			target.remote == branch.upstreamRemoteName && target.name == branch.upstreamBranchName
		let hash =
			(tracking ? branch.customUpstreamHash : nil)
			?? remote?.branches.first { $0.name == target.name }?.hash
		let tip = hash.map { String($0.prefix(12)) } ?? "no known remote commit"
		let urls = remote?.displayPushURLs ?? []
		return
			(["\(branch.name) (\(branch.shortHash)) → \(target.remote)/\(target.name) (\(tip))"] + urls)
			.joined(separator: "\n")
	}

	public var forcePushConfirmationTitle: String {
		"Force Push \(forcePushContext?.branch.name ?? currentBranch?.name ?? "No Branch")?"
	}

	public func apply(_ snapshot: RepositorySnapshot) {
		currentBranch = snapshot.branches.first(where: \.isCurrent)
		operationState = snapshot.operationState
		let nextState = RepositorySyncState(
			remotes: snapshot.remotes,
			pushAction: dependencies.referencesUseCase.pushAction(
				currentBranch: currentBranch,
				remotes: snapshot.remotes,
				operationState: operationState
			)
		)
		if state != nextState {
			state = nextState
		}
	}

	public func reset() {
		networkTask?.cancel()
		networkTask = nil
		activeNetworkRequestID = nil
		pendingPullDivergence = nil
		pendingConfirmation = nil
		activity = nil
		isCancelling = false
		currentBranch = nil
		operationState = .normal
		state = .empty
		isAutomaticFetch = false
		forcePushContext = nil
	}

	public func onDisappear() {
		updateAutomaticFetching(isActive: false)
		networkTask?.cancel()
		networkTask = nil
		activeNetworkRequestID = nil
		activity = nil
		isCancelling = false
		isAutomaticFetch = false
	}

	public func updateAutomaticFetching(isActive: Bool) {
		guard isActive else {
			automaticFetchTask?.cancel()
			automaticFetchTask = nil
			if isAutomaticFetch { networkTask?.cancel() }
			return
		}
		guard automaticFetchTask == nil else { return }
		let interval = dependencies.automaticFetchInterval
		automaticFetchTask = Task { @MainActor [weak self] in
			var delay = min(interval, .seconds(1))
			do {
				while !Task.isCancelled {
					try await Task.sleep(for: delay)
					guard let self else { return }
					delay = interval
					guard !isLoading, dependencies.canAutomaticallyFetch(), pendingConfirmation == nil,
						pendingPullDivergence == nil
					else {
						delay = min(interval, .seconds(1))
						continue
					}
					guard canFetch else { continue }
					requestAutomaticFetch()
				}
			} catch {}
		}
	}

	private func requestAutomaticFetch() {
		guard let repositoryURL = dependencies.repositoryURL() else { return }
		let referencesUseCase = dependencies.referencesUseCase
		requestNetworkMutation(activity: .fetchAll, isAutomatic: true) {
			try await referencesUseCase.fetchAutomatically(at: repositoryURL)
			return nil
		}
	}

	public func didRequestPull() {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let currentBranch,
			canPull
		else { return }
		let previousTask = networkTask
		previousTask?.cancel()
		let requestID = beginNetworkRequest(activity: .pull(currentBranch.name))
		let referencesUseCase = dependencies.referencesUseCase
		networkTask = Task { [weak self] in
			defer { self?.finishNetworkRequest(id: requestID) }
			await previousTask?.value
			do {
				try Task.checkCancellation()
				let preparation = try await referencesUseCase.preparePull(
					expecting: currentBranch, at: repositoryURL
				)
				try Task.checkCancellation()
				guard let self, self.activeNetworkRequestID == requestID,
					self.dependencies.repositoryURL() == repositoryURL
				else { return }
				actions.didProduceSnapshot(preparation.snapshot)
				if case .diverged(let divergence) = preparation.outcome {
					pendingPullDivergence = divergence
				}
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, self.activeNetworkRequestID == requestID,
					self.dependencies.repositoryURL() == repositoryURL
				else {
					return
				}
				actions.didReceiveError(error.localizedDescription)
				await restoreSnapshot(at: repositoryURL, requestID: requestID)
			}
		}
	}

	public func didResolvePull(using resolution: RepositoryPullResolution) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let divergence = pendingPullDivergence,
			!isLoading
		else { return }
		pendingPullDivergence = nil
		let referencesUseCase = dependencies.referencesUseCase
		requestNetworkMutation(activity: .pull(currentBranch?.name)) {
			try await referencesUseCase.resolvePull(
				divergence,
				using: resolution,
				at: repositoryURL
			)
		}
	}

	public func didDismissPullDivergence() {
		pendingPullDivergence = nil
	}

	public func didRequestCancelOperation() {
		guard let networkTask, !isCancelling else { return }
		isCancelling = true
		networkTask.cancel()
	}

	public func didRequestFetchAll() {
		guard let repositoryURL = dependencies.repositoryURL() else { return }
		let referencesUseCase = dependencies.referencesUseCase
		requestNetworkMutation(activity: .fetchAll) {
			try await referencesUseCase.fetchAll(at: repositoryURL)
		}
	}

	public func didRequestFetch(remoteName: String) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			remotes.contains(where: { $0.name == remoteName })
		else { return }
		let referencesUseCase = dependencies.referencesUseCase
		requestNetworkMutation(activity: .fetchRemote(remoteName)) {
			try await referencesUseCase.fetch(
				remote: remoteName,
				at: repositoryURL
			)
		}
	}

	public func didRequestPush(remoteName: String? = nil) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			pushAction != .unavailable
		else { return }
		let referencesUseCase = dependencies.referencesUseCase
		let currentBranch = currentBranch
		let remotes = remotes
		let operationState = operationState
		requestNetworkMutation(activity: .push(currentBranch?.name)) {
			try await referencesUseCase.push(
				currentBranch: currentBranch,
				remotes: remotes,
				operationState: operationState,
				selectedRemoteName: remoteName,
				at: repositoryURL
			)
		}
	}

	public func didPresentForcePushConfirmation(remoteName: String? = nil) {
		guard canStartManualOperation, pushAction != .unavailable, let currentBranch,
			let repositoryURL = dependencies.repositoryURL()
		else { return }
		forcePushContext = (repositoryURL, currentBranch, remotes)
		pendingConfirmation = .forcePush(remoteName: remoteName)
	}

	public func didRequestPushTags(remoteName: String) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			remotes.contains(where: { $0.name == remoteName })
		else { return }
		let referencesUseCase = dependencies.referencesUseCase
		requestNetworkResult(activity: .pushTags(remoteName)) {
			try await referencesUseCase.pushTags(
				remote: remoteName,
				at: repositoryURL
			)
		}
	}

	func didDismissPendingConfirmation() {
		pendingConfirmation = nil
		forcePushContext = nil
	}

	func didConfirmPendingConfirmation() {
		guard let confirmation = pendingConfirmation else { return }
		let context = forcePushContext
		pendingConfirmation = nil
		forcePushContext = nil
		switch confirmation {
		case .forcePush(let remoteName):
			guard let context, dependencies.repositoryURL() == context.repositoryURL,
				currentBranch?.name == context.branch.name, currentBranch?.hash == context.branch.hash,
				currentBranch?.upstream == context.branch.upstream
			else {
				actions.didReceiveError(
					"The repository or branch has changed. Review the branch before force pushing.")
				return
			}
			requestForcePush(remoteName: remoteName, expecting: context.branch, remotes: context.remotes)
		}
	}

	private func requestForcePush(
		remoteName: String?, expecting branch: GitBranch, remotes: [GitRemote]
	) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			pushAction != .unavailable
		else { return }
		let referencesUseCase = dependencies.referencesUseCase
		let operationState = operationState
		requestNetworkMutation(activity: .forcePush(branch.name)) {
			try await referencesUseCase.forcePush(
				currentBranch: branch,
				remotes: remotes,
				operationState: operationState,
				selectedRemoteName: remoteName,
				at: repositoryURL
			)
		}
	}

	private func requestNetworkMutation(
		activity: Activity,
		isAutomatic: Bool = false,
		_ operation: @escaping @MainActor () async throws -> RepositorySnapshot?
	) {
		requestNetworkResult(activity: activity, isAutomatic: isAutomatic) {
			try await RepositoryReferenceMutationResult(snapshot: operation())
		}
	}

	private func requestNetworkResult(
		activity: Activity,
		isAutomatic: Bool = false,
		_ operation: @escaping @MainActor () async throws -> RepositoryReferenceMutationResult
	) {
		guard isAutomatic ? !isLoading : canStartManualOperation,
			let expectedRepositoryURL = dependencies.repositoryURL()
		else { return }
		let previousTask = networkTask
		previousTask?.cancel()
		let requestID = beginNetworkRequest(activity: activity, isAutomatic: isAutomatic)
		networkTask = Task { [weak self] in
			defer { self?.finishNetworkRequest(id: requestID) }
			await previousTask?.value
			do {
				try Task.checkCancellation()
				let result = try await operation()
				try Task.checkCancellation()
				guard let self, self.activeNetworkRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				if isAutomatic {
					actions.didFetchAutomatically()
				} else if let snapshot = result.snapshot {
					actions.didProduceSnapshot(snapshot)
				}
				if let message = result.message { actions.didReceiveError(message) }
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, self.activeNetworkRequestID == requestID,
					self.dependencies.repositoryURL() == expectedRepositoryURL
				else {
					return
				}
				if isAutomatic {
					Self.logger.warning(
						"Automatic fetch failed: \(error.localizedDescription, privacy: .private)")
					actions.didFetchAutomatically()
				} else {
					actions.didReceiveError(error.localizedDescription)
					await restoreSnapshot(at: expectedRepositoryURL, requestID: requestID)
				}
			}
		}
	}

	private func beginNetworkRequest(activity: Activity, isAutomatic: Bool = false) -> Int {
		networkRequestSequence += 1
		activeNetworkRequestID = networkRequestSequence
		self.activity = activity
		isAutomaticFetch = isAutomatic
		isCancelling = false
		return networkRequestSequence
	}

	private func finishNetworkRequest(id: Int) {
		guard activeNetworkRequestID == id else { return }
		networkTask = nil
		activeNetworkRequestID = nil
		activity = nil
		isCancelling = false
		isAutomaticFetch = false
	}

	private func restoreSnapshot(at repositoryURL: URL, requestID: Int) async {
		if let snapshot = try? await dependencies.contentUseCase.loadSnapshot(at: repositoryURL) {
			guard !Task.isCancelled, activeNetworkRequestID == requestID,
				dependencies.repositoryURL() == repositoryURL
			else { return }
			actions.didProduceSnapshot(snapshot)
		}
	}
}

extension GitBranch {
	fileprivate var upstreamBranchName: String? {
		guard let reference = upstreamRemoteReference, reference.hasPrefix("refs/heads/") else {
			return nil
		}
		return String(reference.dropFirst("refs/heads/".count))
	}

	fileprivate func pushDestination(selected: String?, remotes: [GitRemote]) -> (
		remote: String, name: String
	)? {
		if upstream == nil {
			guard let remote = selected ?? (remotes.count == 1 ? remotes.first?.name : nil)
			else { return nil }
			return (remote, name)
		}
		guard let remote = selected ?? pushRemoteName ?? upstreamRemoteName else { return nil }
		if remote == upstreamRemoteName {
			guard let upstreamBranchName else { return nil }
			return (remote, upstreamBranchName)
		}
		return (remote, name)
	}
}
