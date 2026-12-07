public struct GitHubRepositoryReadme: Sendable {
	public let markdown: String?
	public let isTruncated: Bool

	public init(markdown: String?, isTruncated: Bool) {
		self.markdown = markdown
		self.isTruncated = isTruncated
	}
}
