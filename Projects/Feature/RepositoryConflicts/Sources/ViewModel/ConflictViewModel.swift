import DomainRepositoryConflictsInterface
import FeatureRepositoryConflictsInterface
import Foundation
import Observation
import SharedRepositoryStateInterface

@MainActor
@Observable
public final class ConflictViewModel {
	public typealias Actions = ConflictActions

	public typealias Dependencies = ConflictDependencies

	private(set) var resolvedHunkCount = 0
	private(set) var content: GitConflictContent?
	private(set) var isLoadingContent = false
	public private(set) var isLoading = false
	var pendingConfirmation: ConflictConfirmation?
	private(set) var operationState: RepositoryOperationState = .normal

	private let dependencies: Dependencies
	private let actions: Actions
	private var selectedConflict: GitConflict?
	private var activeContentRequestID: Int?
	private var contentRequestSequence = 0
	private var activeMutationRequestID: Int?
	private var mutationRequestSequence = 0
	@ObservationIgnored private var contentTask: Task<Void, Never>?
	@ObservationIgnored private var mutationTask: Task<Void, Never>?

	public init(
		dependencies: Dependencies,
		actions: Actions
	) {
		self.dependencies = dependencies
		self.actions = actions
	}

	deinit {
		contentTask?.cancel()
		mutationTask?.cancel()
	}

	var currentLabel: String {
		switch operationState.operation?.kind {
		case .rebase: return "Target Branch"
		case .applyMailbox, .cherryPick, .revert: return "Current Branch"
		case .merge, .none: return "Current"
		}
	}

	var incomingLabel: String {
		switch operationState.operation?.kind {
		case .rebase: return "Replayed Commit"
		case .applyMailbox: return "Incoming Patch"
		case .cherryPick: return "Picked Commit"
		case .revert: return "Reverted Result"
		case .merge, .none: return "Incoming"
		}
	}

	var oursResolutionLabel: String {
		"Resolve Entire File Using \(currentLabel)"
	}

	var theirsResolutionLabel: String {
		"Resolve Entire File Using \(incomingLabel)"
	}

	public func apply(
		_ snapshot: RepositorySnapshot,
		revalidatesSelectedContent: Bool = true
	) {
		if operationState != snapshot.operationState {
			operationState = snapshot.operationState
		}
		guard let selectedConflict else { return }
		guard
			let refreshedConflict = snapshot.operationState.conflicts.first(where: {
				$0.id == selectedConflict.id
			})
		else {
			didSelectConflict(nil)
			return
		}
		didSelectConflict(
			refreshedConflict,
			forceReload: revalidatesSelectedContent || refreshedConflict != selectedConflict
		)
	}

	public func reset() {
		contentTask?.cancel()
		mutationTask?.cancel()
		contentTask = nil
		mutationTask = nil
		selectedConflict = nil
		resolvedHunkCount = 0
		activeContentRequestID = nil
		activeMutationRequestID = nil
		content = nil
		isLoadingContent = false
		isLoading = false
		pendingConfirmation = nil
		operationState = .normal
	}

	public func onAppear() {
		guard selectedConflict != nil, content == nil, !isLoadingContent else { return }
		didSelectConflict(selectedConflict, forceReload: true)
	}

	public func onDisappear() {
		contentTask?.cancel()
		mutationTask?.cancel()
		contentTask = nil
		mutationTask = nil
		activeContentRequestID = nil
		activeMutationRequestID = nil
		isLoadingContent = false
		isLoading = false
	}

	public func didSelectConflict(_ conflict: GitConflict?, forceReload: Bool = false) {
		let didChangeSelection = selectedConflict?.id != conflict?.id
		guard forceReload || didChangeSelection else { return }
		contentTask?.cancel()
		selectedConflict = conflict
		if didChangeSelection {
			resolvedHunkCount = 0
			pendingConfirmation = nil
			content = nil
		}
		activeContentRequestID = nil
		isLoadingContent = false
		guard let conflict, let repositoryURL = dependencies.repositoryURL() else { return }
		contentRequestSequence += 1
		let requestID = contentRequestSequence
		activeContentRequestID = requestID
		isLoadingContent = true
		contentTask = Task {
			defer {
				if activeContentRequestID == requestID {
					activeContentRequestID = nil
					isLoadingContent = false
				}
			}
			do {
				let loadedContent = try await dependencies.operationsUseCase.loadConflictContent(
					for: conflict,
					at: repositoryURL
				)
				guard !Task.isCancelled, activeContentRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				if content != loadedContent {
					content = loadedContent
				}
			} catch is CancellationError {
				return
			} catch {
				guard !Task.isCancelled, activeContentRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				actions.didReceiveError(error.localizedDescription)
			}
		}
	}

	func canResolveFile(_ conflict: GitConflict) -> Bool {
		selectedConflict == conflict && content?.isSubmodule == false && !isLoadingContent && !isLoading
	}

	func didResolve(_ conflict: GitConflict, using resolution: GitConflictResolution) {
		guard canResolveFile(conflict), let repositoryURL = dependencies.repositoryURL(), let content
		else { return }
		pendingConfirmation = .replaceFile(
			conflict, content, resolution,
			fileActionTitle(conflict, resolution), repositoryURL)
	}

	func fileActionTitle(_ conflict: GitConflict, _ resolution: GitConflictResolution) -> String {
		if resolution == .ours ? !conflict.hasOurs : !conflict.hasTheirs { return "Delete File" }
		return resolution == .ours ? oursResolutionLabel : theirsResolutionLabel
	}

	func didResolve(
		_ hunk: GitConflictHunk,
		in conflict: GitConflict,
		using resolution: GitConflictHunkResolution
	) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let expectedContents = content?.workingTree,
			selectedConflict == conflict,
			content?.hunks.contains(hunk) == true,
			!isLoadingContent,
			!isLoading
		else { return }
		mutationTask?.cancel()
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				guard let self else { return }
				let snapshot = try await dependencies.operationsUseCase.resolveHunk(
					hunk,
					in: conflict,
					using: resolution,
					expecting: expectedContents,
					at: repositoryURL
				)
				let refreshedContent = try await dependencies.operationsUseCase.loadConflictContent(
					for: conflict,
					at: repositoryURL
				)
				guard !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				if selectedConflict == conflict {
					resolvedHunkCount += 1
					content = refreshedContent
				}
				actions.didProduceSnapshot(snapshot)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				actions.didReceiveError(error.localizedDescription)
				if let snapshot = try? await dependencies.contentUseCase.loadSnapshot(
					at: repositoryURL
				) {
					guard !Task.isCancelled, activeMutationRequestID == requestID,
						dependencies.repositoryURL() == repositoryURL
					else { return }
					actions.didProduceSnapshot(snapshot)
				}
			}
		}
	}

	func didMarkResolved(_ conflict: GitConflict) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			!isLoadingContent,
			!isLoading
		else { return }
		mutationTask?.cancel()
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				guard let self else { return }
				let loadedContent = try await dependencies.operationsUseCase.loadConflictContent(
					for: conflict,
					at: repositoryURL
				)
				guard !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				if selectedConflict == conflict, content != loadedContent {
					content = loadedContent
				}
				if loadedContent.hasConflictMarkers || loadedContent.largeWorkingTreeDigest != nil {
					pendingConfirmation = .markResolved(conflict, loadedContent)
					return
				}
				let snapshot = try await dependencies.operationsUseCase.markResolved(
					conflict, expecting: loadedContent,
					at: repositoryURL
				)
				guard !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				actions.didProduceSnapshot(snapshot)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == repositoryURL
				else { return }
				actions.didReceiveError(error.localizedDescription)
			}
		}
	}

	public func didOpenInEditor(_ conflict: GitConflict) {
		guard
			let repositoryURL = dependencies.repositoryURL(),
			let openExternalEditor = dependencies.openExternalEditor
		else { return }
		let fileURL = repositoryURL.appending(path: conflict.path)
		guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
		do {
			let storedBundleIdentifier = dependencies.externalEditorBundleIdentifier()
			try openExternalEditor(
				fileURL,
				storedBundleIdentifier?.isEmpty == false ? storedBundleIdentifier : nil
			)
		} catch {
			actions.didReceiveError(
				"The selected editor is unavailable. Choose another app in Settings."
			)
		}
	}

	func didDismissPendingConfirmation() {
		pendingConfirmation = nil
	}

	func didConfirmPendingConfirmation() {
		if case .replaceFile(let conflict, let reviewed, let resolution, _, let url) =
			pendingConfirmation
		{
			pendingConfirmation = nil
			guard canResolveFile(conflict), content == reviewed, dependencies.repositoryURL() == url
			else {
				actions.didReceiveError("The conflict changed. Review the file before resolving it.")
				return
			}
			requestMutation {
				try await self.dependencies.operationsUseCase.resolve(
					conflict, using: resolution, expecting: reviewed, at: url)
			}
			return
		}
		guard
			case .markResolved(let conflict, let reviewedContent) = pendingConfirmation,
			let repositoryURL = dependencies.repositoryURL(),
			!isLoadingContent,
			!isLoading
		else { return }
		pendingConfirmation = nil
		requestMutation {
			try await self.dependencies.operationsUseCase.markResolved(
				conflict, expecting: reviewedContent,
				at: repositoryURL
			)
		}
	}

	private func requestMutation(
		_ operation: @escaping @MainActor () async throws -> RepositorySnapshot
	) {
		guard
			!isLoadingContent,
			!isLoading,
			let expectedRepositoryURL = dependencies.repositoryURL()
		else { return }
		mutationTask?.cancel()
		let requestID = beginMutation()
		mutationTask = Task { [weak self] in
			defer { self?.finishMutation(id: requestID) }
			do {
				let snapshot = try await operation()
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
				actions.didProduceSnapshot(snapshot)
			} catch is CancellationError {
				return
			} catch {
				guard let self, !Task.isCancelled, activeMutationRequestID == requestID,
					dependencies.repositoryURL() == expectedRepositoryURL
				else { return }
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
