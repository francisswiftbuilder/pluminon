import CoreRepositoryDiff
import CoreRepositoryDiffInterface
import CoreRepositoryUI
import FeatureRepositoryChanges
import FeatureRepositoryChangesDiff
import FeatureRepositoryConflicts
import Foundation
import SharedRepositoryStateInterface
import SwiftUI

struct ChangesDiffPane: View {
	private let searchState: any DiffSearchState
	private let viewModel: ChangesViewModel
	private let diffViewModel: ChangesDiffViewModel
	private let conflictViewModel: ConflictViewModel
	@Bindable private var preferences: WorkspaceDiffPreferences
	let repositoryURL: URL?
	let onOptionsChanged: () -> Void

	init(
		searchState: any DiffSearchState,
		viewModel: ChangesViewModel,
		diffViewModel: ChangesDiffViewModel,
		conflictViewModel: ConflictViewModel,
		preferences: WorkspaceDiffPreferences,
		repositoryURL: URL?,
		onOptionsChanged: @escaping () -> Void
	) {
		self.searchState = searchState
		self.viewModel = viewModel
		self.diffViewModel = diffViewModel
		self.conflictViewModel = conflictViewModel
		_preferences = Bindable(wrappedValue: preferences)
		self.repositoryURL = repositoryURL
		self.onOptionsChanged = onOptionsChanged
	}

	var body: some View {
		VStack(spacing: 0) {
			if let conflict = viewModel.selectedConflict {
				ConflictPreview(
					viewModel: conflictViewModel,
					repositoryURL: repositoryURL,
					conflict: conflict
				)
			} else if viewModel.selectedChangeIDs.count > 1 {
				SelectionSummary(viewModel: viewModel, diffViewModel: diffViewModel)
					.id(viewModel.selectedChangeIDs)
					.id(viewModel.diffRevision)
					.id(preferences.options)
			} else {
				DiffView(
					searchModel: searchState,
					options: $preferences.options,
					presentationMode: $preferences.presentationMode,
					sourceID: viewModel.selectedDiffSourceID,
					diff: diffViewModel.diff,
					imageDiff: diffViewModel.imageDiff,
					changedFileCount: viewModel.changes.count,
					fileName: selectedFileName,
					filePath: selectedFilePath,
					fileState: selectedFileState,
					fileActionTitle: nil,
					lineAction: diffViewModel.selectedDiffLineAction,
					hunkActions: diffViewModel.selectedDiffHunkActions,
					isLoadingDiff: diffViewModel.isLoading,
					isApplyingAction: diffViewModel.isApplyingAction,
					onOptionsChanged: onOptionsChanged,
					onApplyFileAction: {},
					onApplyLine: diffViewModel.didRequestApplyDiffLine,
					onApplyHunk: diffViewModel.didRequestApplyDiffHunk
				)
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.safeAreaInset(edge: .top, spacing: 0) {
			VStack(spacing: 0) {
				ChangesActionBar(viewModel: viewModel)
				Divider()
			}
		}
		.confirmationDialog(
			diffViewModel.pendingConfirmation?.title ?? "Confirm Changes",
			isPresented: pendingConfirmationPresentation
		) {
			if let confirmation = diffViewModel.pendingConfirmation {
				Button(confirmation.actionTitle, role: .destructive) {
					diffViewModel.didConfirmPendingConfirmation()
				}
			}
			Button("Cancel", role: .cancel) {
				diffViewModel.didDismissPendingConfirmation()
			}
		} message: {
			Text(diffViewModel.pendingConfirmation?.message ?? "")
		}
	}

	private struct SelectionSummary: View {
		let viewModel: ChangesViewModel
		let diffViewModel: ChangesDiffViewModel
		@State private var calculatesTotals = false
		@State private var totals: (additions: Int, deletions: Int)?
		@State private var calculationError: String?

		var body: some View {
			let paths = viewModel.selectedFilePaths
			VStack(alignment: .leading, spacing: 10) {
				Text(paths.count == 1 ? "1 file selected" : "\(paths.count) files selected").font(.headline)
				if !viewModel.selectedDiffItems.isEmpty {
					lineSummary
				}
				Divider()
				ScrollView {
					LazyVStack(alignment: .leading, spacing: 8) {
						ForEach(paths, id: \.self) { path in
							Text(path).font(.callout).textSelection(.enabled)
						}
					}
					.frame(maxWidth: .infinity, alignment: .leading)
				}
			}
			.padding(16)
		}

		@ViewBuilder
		private var lineSummary: some View {
			if let totals {
				Text("Selected text changes · +\(totals.additions) −\(totals.deletions)")
					.monospacedDigit()
			} else if calculatesTotals {
				HStack {
					ProgressView().controlSize(.small)
					Button("Cancel") { calculatesTotals = false }
				}
				.task {
					do {
						let result = try await diffViewModel.lineTotals(for: viewModel.selectedDiffItems)
						try Task.checkCancellation()
						totals = result
					} catch is CancellationError {
						if !Task.isCancelled { calculatesTotals = false }
					} catch {
						guard !Task.isCancelled else { return }
						calculationError = error.localizedDescription
						calculatesTotals = false
					}
				}
			} else {
				if let calculationError { Text(calculationError).font(.caption).textSelection(.enabled) }
				Button("Count Selected Text Changes") {
					calculationError = nil
					calculatesTotals = true
				}
				.help(
					"Count added and removed lines in the selected changes, excluding unresolved conflicts and images."
				)
			}
		}
	}

	private var pendingConfirmationPresentation: Binding<Bool> {
		Binding(
			get: { diffViewModel.pendingConfirmation != nil },
			set: { isPresented in
				if !isPresented {
					diffViewModel.didDismissPendingConfirmation()
				}
			}
		)
	}

	private var selectedFileName: String? {
		selectedFilePath.map { URL(fileURLWithPath: $0).lastPathComponent }
	}

	private var selectedFilePath: String? {
		viewModel.selectedConflict?.path
			?? viewModel.selectedChange?.path
			?? viewModel.selectedAmendChange?.path
	}

	private var selectedFileState: GitFileState? {
		viewModel.selectedConflict == nil ? viewModel.selectedFileState : .unmerged
	}

}
