import CoreRepositoryDiffInterface
import CoreRepositorySearch
import CoreRepositorySearchInterface
import CoreRepositoryUI
import SwiftUI

enum AppDiffPresentationViews {
	static let views = DiffPresentationViews(
		loading: RepositoryStatusViews.loading,
		empty: RepositoryStatusViews.empty,
		searchBar: { search in
			guard let model = (search as? RepositoryDiffSearchState)?.model else {
				return AnyView(EmptyView())
			}
			return AnyView(RepositoryFindBar(model: model, prompt: "Find in Diff"))
		},
		searchFocus: { view, search in
			AnyView(
				view.focusedSceneValue(
					\.repositoryFindActions, (search as? RepositoryDiffSearchState)?.model))
		}
	)
}
