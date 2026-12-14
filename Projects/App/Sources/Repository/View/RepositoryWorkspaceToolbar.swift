import FeatureRepositoryOperations
import FeatureRepositoryReferences
import FeatureRepositoryRemotes
import FeatureRepositorySync
import SwiftUI

struct RepositoryWorkspaceToolbar: ToolbarContent {
	let viewModel: WorkspaceViewModel
	private let operationViewModel: RepositoryOperationViewModel
	private let referencesViewModel: RepositoryReferencesViewModel
	private let syncViewModel: RepositorySyncViewModel
	private let remotesViewModel: RemotesViewModel
	private let allowsRepositoryActions: Bool
	let onCreateBranch: () -> Void

	init(
		viewModel: WorkspaceViewModel,
		operationViewModel: RepositoryOperationViewModel,
		referencesViewModel: RepositoryReferencesViewModel,
		syncViewModel: RepositorySyncViewModel,
		remotesViewModel: RemotesViewModel,
		allowsRepositoryActions: Bool,
		onCreateBranch: @escaping () -> Void
	) {
		self.viewModel = viewModel
		self.operationViewModel = operationViewModel
		self.referencesViewModel = referencesViewModel
		self.syncViewModel = syncViewModel
		self.remotesViewModel = remotesViewModel
		self.allowsRepositoryActions = allowsRepositoryActions
		self.onCreateBranch = onCreateBranch
	}

	var activityDescription: String? {
		guard allowsRepositoryActions else { return nil }
		if syncViewModel.isCancelling { return String(localized: "Cancelling Git Operation…") }
		let branchName = referencesViewModel.switchingBranchName
		if let activity = syncViewModel.activity,
			branchName == nil || syncViewModel.isBlockingLocalRefresh
		{
			return activity.statusDescription
		}
		if let branchName {
			return "Switching to \(branchName)"
		}
		if viewModel.isLoading {
			return viewModel.isLoadingContent ? "Loading Repository" : "Refreshing Repository"
		}
		return nil
	}

	var idleStatusDescription: String? {
		guard allowsRepositoryActions, !isMutating, !remotesViewModel.isLoading,
			referencesViewModel.operationState.isIdle,
			let branch = referencesViewModel.currentBranch,
			let upstream = branch.upstream,
			let remoteName = branch.upstreamRemoteName,
			let remote = remotesViewModel.remotes.first(where: { $0.name == remoteName })
		else { return nil }

		if remote.fetchError != nil { return "Fetch failed" }
		guard let lastFetch = remote.lastFetchedAt else { return "Not fetched this session" }
		let upstreamHash =
			branch.customUpstreamHash
			?? remote.branches.first(where: { $0.fullName == upstream })?.hash
		guard upstreamHash == branch.hash else { return nil }
		return "Up to date · Fetched \(lastFetch.formatted(date: .abbreviated, time: .shortened))"
	}

	var branchName: String? {
		guard allowsRepositoryActions else { return nil }
		return referencesViewModel.currentBranchName
	}

	var body: some ToolbarContent {
		ToolbarSpacer(.flexible, placement: .primaryAction)

		ToolbarItemGroup(placement: .primaryAction) {
			Button("New Branch", systemImage: "arrow.triangle.branch", action: onCreateBranch)
				.disabled(
					!allowsRepositoryActions || !referencesViewModel.canCreateBranch || isMutating
						|| syncViewModel.isBlockingLocalRefresh
				)
				.help("Create a Branch from \(referencesViewModel.currentBranchName)")

			Button("Refresh", systemImage: "arrow.clockwise") {
				viewModel.didRequestRefresh()
			}
			.disabled(
				!allowsRepositoryActions || viewModel.isLoading || isMutating
					|| syncViewModel.isBlockingLocalRefresh
			)
			.help("Refresh Repository")
		}

		ToolbarSpacer(.fixed, placement: .primaryAction)

		ToolbarItemGroup(placement: .primaryAction) {
			RepositoryFetchToolbarControl(
				syncViewModel: syncViewModel, remotesViewModel: remotesViewModel
			)
			.disabled(!allowsRepositoryActions || isMutating)
			RepositoryPullToolbarControl(viewModel: syncViewModel)
				.disabled(!allowsRepositoryActions || isMutating)
			RepositoryPushMenu(viewModel: syncViewModel)
				.disabled(!allowsRepositoryActions || isMutating)
			if allowsRepositoryActions, let activity = syncViewModel.activity {
				Button(activity.cancellationLabel, systemImage: "xmark.circle") {
					syncViewModel.didRequestCancelOperation()
				}
				.disabled(syncViewModel.isCancelling)
				.help(activity.cancellationLabel)
			}
		}
	}

	private var isMutating: Bool {
		operationViewModel.isLoading || referencesViewModel.isLoading
	}
}
