public struct PreparedRepositoryReadme: Sendable {
	public let blocks: [RepositoryReadmeBlock]
	public let isTruncated: Bool

	public init(blocks: [RepositoryReadmeBlock], isTruncated: Bool) {
		self.blocks = blocks
		self.isTruncated = isTruncated
	}
}
