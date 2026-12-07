import CoreRepositoryDiffInterface
import SharedGitDiffInterface
import SwiftUI

struct DiffViewer: View {
	@Environment(\.diffPresentationViews) private var presentationViews
	let searchModel: (any DiffSearchState)?
	let document: DiffDocument
	let hunks: [DiffHunk]
	let presentationMode: DiffPresentationMode
	let filePath: String?
	let lineAction: GitDiffLineAction?
	let hunkActions: [GitDiffHunkAction]
	let isApplyingAction: Bool
	let onApplyLine: (GitDiffLineSelection, GitDiffLineAction) -> Void
	let onApplyHunk: (GitDiffHunkSelection, GitDiffHunkAction) -> Void

	var body: some View {
		let content = Group {
			switch presentationMode {
			case .sideBySide:
				DiffSideBySideView(
					hunks: hunks,
					filePath: filePath,
					searchModel: searchModel,
					lineAction: lineAction,
					hunkActions: hunkActions,
					isApplyingAction: isApplyingAction,
					onApplyLine: onApplyLine,
					onApplyHunk: onApplyHunk
				)
			case .unified:
				DiffUnifiedView(
					document: document,
					hunks: hunks,
					filePath: filePath,
					searchModel: searchModel,
					lineAction: lineAction,
					hunkActions: hunkActions,
					isApplyingAction: isApplyingAction,
					onApplyLine: onApplyLine,
					onApplyHunk: onApplyHunk
				)
			}
		}
		.safeAreaInset(edge: .top) {
			if let searchModel, searchModel.isPresented {
				presentationViews.searchBar(for: searchModel)
			}
		}
		.onAppear { updateSearchSources() }
		.onChange(of: document) { _, _ in updateSearchSources() }
		if let searchModel { return presentationViews.focus(AnyView(content), on: searchModel) }
		return AnyView(content)
	}

	private func updateSearchSources() {
		searchModel?.update(
			sources: document.lines.map {
				RepositorySearchSource(id: $0.id, text: $0.sourceText)
			}
		)
	}
}

#Preview {
	let diff = """
		@@ -1,2 +1,2 @@
		-let timeout = 30
		+let timeout = 60
		 context
		"""
	let document = DiffDocument(lines: DiffParser.parse(diff))
	DiffViewer(
		searchModel: nil,
		document: document,
		hunks: (try? DiffHunk.build(from: document)) ?? [],
		presentationMode: .sideBySide,
		filePath: "Sources/App.swift",
		lineAction: .stage,
		hunkActions: [.stage, .discard],
		isApplyingAction: false,
		onApplyLine: { _, _ in },
		onApplyHunk: { _, _ in }
	)
	.frame(width: 720, height: 360)
}
