public struct RepositorySnapshot: Sendable {
	public struct CommitReview: Equatable, Sendable {
		public let branchReference: String?
		public let headHash: String?
		public let indexFingerprint: String
		public let operation: RepositoryOperation?

		public init(
			branchReference: String?, headHash: String?, indexFingerprint: String,
			operation: RepositoryOperation?
		) {
			self.branchReference = branchReference
			self.headHash = headHash
			self.indexFingerprint = indexFingerprint
			self.operation = operation
		}
	}

	public let commitReview: CommitReview?
	public let changes: [WorkingTreeChange]
	public let amendChanges: [GitAmendChange]
	public let commits: [GitCommit]
	public let branches: [GitBranch]
	public let remotes: [GitRemote]
	public let operationState: RepositoryOperationState
	public let tags: [GitTag]
	public let stashes: [GitStash]
	public let fileTree: [RepositoryTreeNode]
	public let historyWarning: String?
	public let tagsWarning: String?

	public init(
		changes: [WorkingTreeChange],
		amendChanges: [GitAmendChange],
		commits: [GitCommit],
		branches: [GitBranch],
		remotes: [GitRemote],
		operationState: RepositoryOperationState,
		tags: [GitTag],
		stashes: [GitStash],
		fileTree: [RepositoryTreeNode],
		historyWarning: String? = nil,
		tagsWarning: String? = nil,
		commitReview: CommitReview? = nil
	) {
		self.changes = changes
		self.amendChanges = amendChanges
		self.commits = commits
		self.branches = branches
		self.remotes = remotes
		self.operationState = operationState
		self.tags = tags
		self.stashes = stashes
		self.fileTree = fileTree
		self.historyWarning = historyWarning
		self.tagsWarning = tagsWarning
		self.commitReview = commitReview
	}
}
