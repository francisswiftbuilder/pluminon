import CoreRepositoryDiffInterface
import CoreRepositoryUI
import FeatureRepositoryChanges
import FeatureRepositoryChangesDiff
import FeatureRepositoryCommit
import FeatureRepositoryCommitPlanning
import FeatureRepositoryConflicts
import SwiftUI

public struct ChangesView: View {
	private let diffSearchState: any DiffSearchState
	private let viewModel: ChangesViewModel
	private let diffViewModel: ChangesDiffViewModel
	private let commitViewModel: CommitViewModel
	private let planningViewModel: CommitPlanViewModel?
	private let conflictViewModel: ConflictViewModel
	private let diffPreferences: WorkspaceDiffPreferences
	private let repositoryName: String
	private let currentBranchStatus: String
	private let repositoryURL: URL?
	private let saveStash: (() -> Void)?
	private let onDiffOptionsChanged: () -> Void

	public init(
		diffSearchState: any DiffSearchState,
		viewModel: ChangesViewModel,
		diffViewModel: ChangesDiffViewModel,
		commitViewModel: CommitViewModel,
		planningViewModel: CommitPlanViewModel?,
		conflictViewModel: ConflictViewModel,
		diffPreferences: WorkspaceDiffPreferences,
		repositoryName: String,
		currentBranchStatus: String,
		repositoryURL: URL?,
		saveStash: (() -> Void)? = nil,
		onDiffOptionsChanged: @escaping () -> Void
	) {
		self.diffSearchState = diffSearchState
		self.viewModel = viewModel
		self.diffViewModel = diffViewModel
		self.commitViewModel = commitViewModel
		self.planningViewModel = planningViewModel
		self.conflictViewModel = conflictViewModel
		self.diffPreferences = diffPreferences
		self.repositoryName = repositoryName
		self.currentBranchStatus = currentBranchStatus
		self.repositoryURL = repositoryURL
		self.onDiffOptionsChanged = onDiffOptionsChanged
		self.saveStash = saveStash
	}

	public var body: some View {
		EqualWidthHSplitView(
			proportions: [0.27, 0.50, 0.23],
			minimumWidths: [200, 300, 210]
		) {
			ChangesListView(viewModel: viewModel, onOpenConflict: conflictViewModel.didOpenInEditor) {
				conflict in
				ConflictActionsView(
					viewModel: conflictViewModel, conflict: conflict, repositoryURL: repositoryURL)
			}
			.frame(maxWidth: .infinity)
		} center: {
			ConflictPresentationHost(viewModel: conflictViewModel) {
				ChangesDiffPane(
					searchState: diffSearchState,
					viewModel: viewModel,
					diffViewModel: diffViewModel,
					conflictViewModel: conflictViewModel,
					preferences: diffPreferences,
					repositoryURL: repositoryURL,
					onOptionsChanged: onDiffOptionsChanged
				)
				.frame(maxWidth: .infinity)
			}
		} trailing: {
			ChangesInspectorPane(viewModel: viewModel, diffViewModel: diffViewModel)
				.frame(maxWidth: .infinity)
		}
		.adaptiveInspector()
		.navigationTitle(repositoryName)
		.navigationSubtitle(currentBranchStatus)
		.safeAreaInset(edge: .bottom) {
			CommitBar(
				viewModel: commitViewModel, includedCount: viewModel.includedCount,
				hiddenCount: viewModel.hiddenIncludedCount, saveStash: saveStash
			) {
				if let planningViewModel {
					CommitPlanButton(
						viewModel: planningViewModel,
						isEnabled: !commitViewModel.isLoading && !commitViewModel.isAmendingCommit)
				}
			}
		}
	}
}
