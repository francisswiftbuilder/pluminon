import SwiftUI

@MainActor
public protocol RepositoryStatusViewFactory {
	static func loading(_ title: String) -> AnyView
	static func empty(_ title: String, _ message: String, _ systemImage: String) -> AnyView
}
