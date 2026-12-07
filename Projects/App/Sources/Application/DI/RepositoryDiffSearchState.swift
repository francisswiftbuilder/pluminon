import CoreRepositoryDiffInterface
import CoreRepositorySearch
import SharedGitDiffInterface

@MainActor
final class RepositoryDiffSearchState: DiffSearchState {
	let model: RepositorySearchViewModel

	init(model: RepositorySearchViewModel) {
		self.model = model
	}

	var query: String { model.query }
	var isPresented: Bool { model.isPresented }
	var currentMatchID: String? { model.currentMatchID }
	var currentSourceID: Int? { model.currentSourceID }

	func activeRange(for sourceID: Int) -> DiffTextRange? {
		model.activeRange(for: sourceID)
	}

	func update(sources: [RepositorySearchSource]) {
		model.update(sources: sources)
	}
}
