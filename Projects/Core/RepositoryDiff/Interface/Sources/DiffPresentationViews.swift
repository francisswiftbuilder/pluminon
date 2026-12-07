import SwiftUI

public struct DiffPresentationViews: Sendable {
	private let makeLoading: @Sendable @MainActor (String) -> AnyView
	private let makeEmpty: @Sendable @MainActor (String, String, String) -> AnyView
	private let makeSearchBar: @Sendable @MainActor (any DiffSearchState) -> AnyView
	private let applySearchFocus: @Sendable @MainActor (AnyView, any DiffSearchState) -> AnyView

	public init(
		loading: @escaping @Sendable @MainActor (String) -> AnyView,
		empty: @escaping @Sendable @MainActor (String, String, String) -> AnyView,
		searchBar: @escaping @Sendable @MainActor (any DiffSearchState) -> AnyView,
		searchFocus: @escaping @Sendable @MainActor (AnyView, any DiffSearchState) -> AnyView
	) {
		makeLoading = loading
		makeEmpty = empty
		makeSearchBar = searchBar
		applySearchFocus = searchFocus
	}

	@MainActor
	public func loading(title: String) -> AnyView { makeLoading(title) }

	@MainActor
	public func empty(title: String, message: String = "", systemImage: String) -> AnyView {
		makeEmpty(title, message, systemImage)
	}

	@MainActor
	public func searchBar(for search: any DiffSearchState) -> AnyView { makeSearchBar(search) }

	@MainActor
	public func focus(_ view: AnyView, on search: any DiffSearchState) -> AnyView {
		applySearchFocus(view, search)
	}

	fileprivate static let fallback = Self(
		loading: { AnyView(ProgressView($0)) },
		empty: { title, message, icon in
			AnyView(ContentUnavailableView(title, systemImage: icon, description: Text(message)))
		},
		searchBar: { _ in AnyView(EmptyView()) },
		searchFocus: { view, _ in view }
	)
}

extension EnvironmentValues {
	@Entry public var diffPresentationViews = DiffPresentationViews.fallback
}
