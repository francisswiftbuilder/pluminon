import CoreRepositoryDiffInterface
import SharedGitDiffInterface
import SwiftUI

public struct CommitDiffView: View {
	@Environment(\.diffPresentationViews) private var presentationViews
	@State private var viewerModel = DiffViewerViewModel()
	private let searchModel: any DiffSearchState
	@Binding var options: GitDiffOptions
	@Binding var presentationMode: DiffPresentationMode
	let file: CommitDiffFile?
	let imageDiff: GitImageDiff?
	let beforeImageTitle: String
	let afterImageTitle: String
	let changedFileCount: Int
	let isLoading: Bool
	let onOptionsChanged: () -> Void

	public init(
		searchModel: any DiffSearchState,
		options: Binding<GitDiffOptions>,
		presentationMode: Binding<DiffPresentationMode>,
		file: CommitDiffFile?,
		imageDiff: GitImageDiff?,
		beforeImageTitle: String,
		afterImageTitle: String,
		changedFileCount: Int,
		isLoading: Bool,
		onOptionsChanged: @escaping () -> Void
	) {
		self.searchModel = searchModel
		_options = options
		_presentationMode = presentationMode
		self.file = file
		self.imageDiff = imageDiff
		self.beforeImageTitle = beforeImageTitle
		self.afterImageTitle = afterImageTitle
		self.changedFileCount = changedFileCount
		self.isLoading = isLoading
		self.onOptionsChanged = onOptionsChanged
	}

	public var body: some View {
		VStack(spacing: 0) {
			diffContent
				.clipped()
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.safeAreaInset(edge: .top, spacing: 0) {
			VStack(spacing: 0) {
				diffHeader
					.frame(maxWidth: .infinity)
					.background(.bar)
				Divider()
			}
		}
		.safeAreaInset(edge: .bottom) {
			if file != nil {
				diffFooter
			}
		}
		.task(id: viewerInput) {
			await viewerModel.update(input: viewerInput)
		}
	}

	private var diffFooter: some View {
		VStack(spacing: 0) {
			Divider()
			HStack(spacing: 12) {
				if !isImageFile {
					DiffStatisticsView(document: displayedDocument)
				}
				Spacer(minLength: 0)
			}
			.font(.caption)
			.padding(.horizontal, 16)
			.frame(height: 28)
		}
		.background(.bar)
	}

	@ViewBuilder
	private var diffHeader: some View {
		if file != nil {
			VStack(alignment: .leading, spacing: 4) {
				HStack(spacing: 8) {
					Text(URL(fileURLWithPath: displayedFilePath).lastPathComponent)
						.font(.subheadline.weight(.semibold))
						.lineLimit(1)
					Spacer(minLength: 8)
					if !isImageFile {
						DiffOptionsMenu(
							options: $options,
							presentationMode: $presentationMode,
							onChange: onOptionsChanged
						)
					}
				}

				Text(displayedFilePath)
					.font(.caption)
					.foregroundStyle(.secondary)
					.lineLimit(1)
					.truncationMode(.middle)
			}
			.padding(.horizontal, 16)
			.padding(.vertical, 10)
		} else {
			HStack {
				Text("Changes")
					.font(.subheadline.weight(.semibold))
				Spacer()
				DiffOptionsMenu(
					options: $options,
					presentationMode: $presentationMode,
					onChange: onOptionsChanged
				)
			}
			.padding(.horizontal, 16)
			.padding(.vertical, 14)
		}
	}

	@ViewBuilder
	private var diffContent: some View {
		if isLoading {
			presentationViews.loading(title: "Loading Commit Diff")
		} else if file != nil {
			if let imageDiff {
				ImageDiffView(
					diff: imageDiff,
					beforeTitle: beforeImageTitle,
					afterTitle: afterImageTitle
				)
			} else if isImageFile {
				presentationViews.empty(
					title: "Image Preview Unavailable",
					message: "Neither revision contains a supported image.",
					systemImage: "photo.badge.exclamationmark"
				)
			} else if viewerModel.presentation == nil {
				presentationViews.loading(title: "Loading Commit Diff")
			} else if viewerModel.presentation?.document.lines.isEmpty == true {
				presentationViews.empty(
					title: "No Text Diff",
					systemImage: "doc"
				)
			} else if let presentation = viewerModel.presentation {
				DiffViewer(
					searchModel: searchModel,
					document: presentation.document,
					hunks: presentation.hunks,
					presentationMode: presentationMode,
					filePath: presentation.input.filePath,
					lineAction: nil,
					hunkActions: [],
					isApplyingAction: false,
					onApplyLine: { _, _ in },
					onApplyHunk: { _, _ in }
				)
				.id(presentation.revision)
			}
		} else {
			presentationViews.empty(
				title: "No File Selected",
				systemImage: "doc.text.magnifyingglass"
			)
		}
	}

	private var viewerInput: DiffViewerViewModel.Input {
		DiffViewerViewModel.Input(sourceID: file?.id, filePath: file?.path, diff: file?.diff ?? "")
	}

	private var displayedDocument: DiffDocument {
		viewerModel.presentation?.document ?? .empty
	}

	private var displayedFilePath: String {
		if currentFileIsImage || isLoading {
			return file?.path ?? ""
		}
		return viewerModel.presentation?.input.filePath ?? file?.path ?? ""
	}

	private var currentFileIsImage: Bool {
		file.map { DiffImageFileSupport.isSupported(path: $0.path) } == true
	}

	private var isImageFile: Bool {
		DiffImageFileSupport.isSupported(path: displayedFilePath)
	}
}
