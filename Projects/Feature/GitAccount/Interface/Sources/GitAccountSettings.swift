import Foundation

public struct GitAccountSettings {
	public let identityURL: URL

	public init(identityURL: URL) {
		self.identityURL = identityURL
	}
}
