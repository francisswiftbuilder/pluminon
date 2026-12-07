import Foundation

public struct RuntimeConfiguration: Sendable {
	public let displayName: String
	public let dataNamespace: String
	public let credentialNamespace: String
	public let applicationSupportURL: URL

	public init(
		displayName: String, dataNamespace: String, credentialNamespace: String,
		applicationSupportURL: URL
	) {
		self.displayName = displayName
		self.dataNamespace = dataNamespace
		self.credentialNamespace = credentialNamespace
		self.applicationSupportURL = applicationSupportURL
	}
}
