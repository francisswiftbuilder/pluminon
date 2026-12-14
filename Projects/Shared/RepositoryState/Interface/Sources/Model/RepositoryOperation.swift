public struct RepositoryOperation: Hashable, Sendable {
	public let kind: RepositoryOperationKind
	public let progress: RepositoryOperationProgress?
	public let identity: String?

	public init(
		kind: RepositoryOperationKind, progress: RepositoryOperationProgress? = nil,
		identity: String? = nil
	) {
		self.kind = kind
		self.progress = progress
		self.identity = identity
	}
}
