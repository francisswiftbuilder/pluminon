import CoreRepositoryUIInterface
import SwiftUI

public enum RepositoryStatusViews: RepositoryStatusViewFactory {
	public static func loading(_ title: String) -> AnyView {
		AnyView(LoadingStateView(title: title))
	}

	public static func empty(_ title: String, _ message: String, _ systemImage: String) -> AnyView {
		AnyView(EmptyStateView(title: title, message: message, systemImage: systemImage))
	}
}
