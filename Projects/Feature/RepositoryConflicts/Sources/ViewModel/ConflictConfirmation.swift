import DomainRepositoryConflictsInterface
import SharedRepositoryStateInterface

enum ConflictConfirmation {
	case markResolved(GitConflict, GitConflictContent)

	var title: String {
		"Mark Conflict as Resolved?"
	}

	var message: String {
		switch self {
		case .markResolved(_, let content):
			return content.hasConflictMarkers
				? "Conflict markers are still present in this file. Git will accept the file as resolved anyway."
				: "This file is too large to check in Pluminon. Review it before marking the conflict as resolved."
		}
	}

	var actionTitle: String {
		"Mark Resolved Anyway"
	}
}
