import DomainRepositoryConflictsInterface
import Foundation
import SharedRepositoryStateInterface

enum ConflictConfirmation {
	case markResolved(GitConflict, GitConflictContent)
	case replaceFile(GitConflict, GitConflictContent, GitConflictResolution, String, URL)

	var title: String {
		switch self {
		case .markResolved: return "Mark Conflict as Resolved?"
		case .replaceFile: return actionTitle + "?"
		}
	}

	var message: String {
		switch self {
		case .replaceFile(let conflict, _, _, _, _):
			return
				"This will replace any partial resolutions and stage the entire change to “\(conflict.path)”. The previous working copy, if present, will move to the Trash."
		case .markResolved(_, let content):
			return content.hasConflictMarkers
				? "Conflict markers are still present in this file. Git will accept the file as resolved anyway."
				: "This file is too large to check in Pluminon. Review it before marking the conflict as resolved."
		}
	}

	var actionTitle: String {
		switch self {
		case .markResolved: return "Mark Resolved Anyway"
		case .replaceFile(_, _, _, let title, _): return title
		}
	}
}
