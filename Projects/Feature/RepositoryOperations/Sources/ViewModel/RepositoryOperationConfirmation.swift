import Foundation
import SharedRepositoryStateInterface

enum RepositoryOperationConfirmation {
	case operation(RepositoryOperationAction, RepositoryOperation, URL)
	case hardReset(RepositoryResetPresentation)

	var title: String {
		switch self {
		case .operation(let action, let reviewed, _):
			let operation = reviewed.kind
			return operationTitle(action: action, operation: operation)
		case .hardReset: return "Hard Reset"
		}
	}

	var message: String {
		switch self {
		case .operation(let action, let reviewed, _):
			let operation = reviewed.kind
			switch action {
			case .abort:
				return
					"The in-progress \(operationDisplayName(operation).lowercased()) and its current resolution work will be discarded."
			case .skip:
				if operation == .applyMailbox { return "The current patch will be skipped." }
				return
					"The current commit will be omitted from the in-progress \(operationDisplayName(operation).lowercased())."
			case .continue:
				return "The \(operationDisplayName(operation).lowercased()) will continue."
			}
		case .hardReset(let presentation):
			return
				"The branch “\(presentation.context.branchName)” will move to \(presentation.commit.shortHash), discarding tracked changes. The reset will stop if untracked or ignored files would be overwritten."
		}
	}

	var actionTitle: String {
		switch self {
		case .operation(let action, let reviewed, _):
			let operation = reviewed.kind
			return operationTitle(action: action, operation: operation)
		case .hardReset: return "Hard Reset"
		}
	}

	private func operationTitle(
		action: RepositoryOperationAction,
		operation: RepositoryOperationKind
	) -> String {
		switch action {
		case .continue: return "Continue \(operationDisplayName(operation))"
		case .skip: return operation == .applyMailbox ? "Skip Patch" : "Skip Commit"
		case .abort: return "Abort \(operationDisplayName(operation))"
		}
	}

	private func operationDisplayName(_ operation: RepositoryOperationKind) -> String {
		switch operation {
		case .merge: return "Merge"
		case .rebase: return "Rebase"
		case .applyMailbox: return "Patch Application"
		case .cherryPick: return "Cherry-pick"
		case .revert: return "Revert"
		}
	}
}
