public enum RepositoryOperationKind: String, Hashable, Sendable {
	case merge
	case rebase
	case applyMailbox
	case cherryPick
	case revert
}
