import Foundation

public struct GitRemote: Identifiable, Hashable, Sendable {
	public let name: String
	public let fetchURLs: [String]
	public let pushURLs: [String]
	public let effectivePushURLs: [String]
	public let branches: [GitRemoteBranch]
	public let lastFetchedAt: Date?
	public let fetchError: String?

	public var id: String { name }
	public var fetchURL: String? { fetchURLs.first }
	public var pushURL: String? { pushURLs.first }
	public var displayFetchURLs: [String] { fetchURLs.map(Self.displayURL) }
	public var displayPushURLs: [String] { effectivePushURLs.map(Self.displayURL) }

	private static func displayURL(_ value: String) -> String {
		if value.contains("://") {
			guard var components = URLComponents(string: value) else { return "Invalid URL" }
			components.user = nil
			components.password = nil
			components.query = nil
			components.fragment = nil
			return components.string ?? "Invalid URL"
		}
		return String(value.prefix { $0 != "?" && $0 != "#" }.split(separator: "@").last ?? "")
	}

	public var hasMultipleURLs: Bool { fetchURLs.count > 1 || pushURLs.count > 1 }

	public init(
		name: String,
		fetchURL: String?,
		pushURL: String?,
		branches: [GitRemoteBranch] = []
	) {
		self.init(
			name: name,
			fetchURLs: fetchURL.map { [$0] } ?? [],
			pushURLs: pushURL.map { [$0] } ?? [],
			branches: branches
		)
	}

	public init(
		name: String, fetchURLs: [String], pushURLs: [String], branches: [GitRemoteBranch] = [],
		effectivePushURLs: [String]? = nil,
		lastFetchedAt: Date? = nil,
		fetchError: String? = nil
	) {
		self.name = name
		self.fetchURLs = fetchURLs
		self.pushURLs = pushURLs
		self.effectivePushURLs = effectivePushURLs ?? (pushURLs.isEmpty ? fetchURLs : pushURLs)
		self.branches = branches
		self.lastFetchedAt = lastFetchedAt
		self.fetchError = fetchError
	}
}
