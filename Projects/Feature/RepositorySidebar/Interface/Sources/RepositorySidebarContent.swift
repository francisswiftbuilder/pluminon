import SharedRepositoryStateInterface

public struct RepositorySidebarContent {
	public let changeCount: Int
	public let branches: [GitBranch]
	public let tags: [GitTag]
	public let remotes: [GitRemote]
	public let remoteBranches: [GitRemoteBranch]
	public let stashes: [GitStash]

	public init(
		changeCount: Int, branches: [GitBranch], tags: [GitTag], remotes: [GitRemote],
		remoteBranches: [GitRemoteBranch], stashes: [GitStash]
	) {
		self.changeCount = changeCount
		self.branches = branches
		self.tags = tags
		self.remotes = remotes
		self.remoteBranches = remoteBranches
		self.stashes = stashes
	}
}
