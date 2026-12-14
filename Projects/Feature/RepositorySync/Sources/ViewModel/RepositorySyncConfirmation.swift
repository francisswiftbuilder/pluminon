enum RepositorySyncConfirmation {
	case forcePush(remoteName: String?)

	var title: String {
		"Force Push with Lease"
	}

	var message: String {
		switch self {
		case .forcePush(let remoteName):
			let destination = remoteName.map { " on \($0)" } ?? ""
			return
				"Remote history\(destination) may be rewritten. Git will reject the push if the remote has changed since the last review."
		}
	}

	var actionTitle: String {
		"Force Push with Lease"
	}
}
