import SharedRepositoryStateInterface
import SwiftUI

public struct ConflictActionsView: View {
	private let viewModel: ConflictViewModel
	private let conflict: GitConflict
	private let repositoryURL: URL?

	public init(viewModel: ConflictViewModel, conflict: GitConflict, repositoryURL: URL?) {
		self.viewModel = viewModel
		self.conflict = conflict
		self.repositoryURL = repositoryURL
	}

	public var body: some View {
		Button(viewModel.oursResolutionLabel, systemImage: "arrow.down.doc") {
			viewModel.didResolve(conflict, using: .ours)
		}
		.disabled(!viewModel.canResolveFile(conflict))
		Button(viewModel.theirsResolutionLabel, systemImage: "arrow.down.doc.fill") {
			viewModel.didResolve(conflict, using: .theirs)
		}
		.disabled(!viewModel.canResolveFile(conflict))
		Divider()
		Button("Mark Resolved", systemImage: "checkmark.circle") {
			viewModel.didMarkResolved(conflict)
		}
		Button("Open in Editor", systemImage: "square.and.pencil") {
			viewModel.didOpenInEditor(conflict)
		}
		.disabled(!conflictFileExists(conflict))
	}

	private func conflictFileExists(_ conflict: GitConflict) -> Bool {
		guard let repositoryURL else { return false }
		return FileManager.default.fileExists(atPath: repositoryURL.appending(path: conflict.path).path)
	}
}
