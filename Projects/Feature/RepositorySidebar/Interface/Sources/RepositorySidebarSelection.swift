public enum RepositorySidebarSelection: Hashable, Sendable {
	case section(WorkspaceSection)
	case branch(id: String)
	case remote(id: String)
	case remoteBranch(id: String)
	case tag(id: String)
	case stash(id: String)

	public var destinationSection: WorkspaceSection {
		switch self {
		case .section(let section): section
		case .branch, .remoteBranch, .tag: .history
		case .remote: .remotes
		case .stash: .stashes
		}
	}
}
