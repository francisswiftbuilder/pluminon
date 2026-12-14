import Foundation

public enum GitRepositoryError: LocalizedError, Sendable {
	case invalidRepository
	case invalidRemoteURL
	case repositoryAlreadyExists
	case authentication(String)
	case hostVerification(String)
	case network(String)
	case timeout
	case commandFailed(String)
	case referenceOperationFailed(message: String, details: String)
	case invalidOutput
	case invalidFilePath
	case fileUnavailable
	case fileTooLarge

	public var errorDescription: String? {
		switch self {
		case .invalidRepository:
			return "Choose a folder that contains a Git repository."
		case .invalidRemoteURL:
			return "Enter a valid Git repository URL."
		case .repositoryAlreadyExists:
			return "A folder with this name already exists at the selected location."
		case .authentication(let message):
			return message.isEmpty ? "Git authentication failed." : message
		case .hostVerification(let message):
			return message.isEmpty ? "The identity of the remote host could not be verified." : message
		case .network(let message):
			return message.isEmpty ? "Could not connect to the remote repository." : message
		case .timeout:
			return "The Git network request timed out."
		case .commandFailed(let message):
			return message.isEmpty ? "The Git command failed." : message
		case .referenceOperationFailed(let message, _):
			return message
		case .invalidOutput:
			return "Could not read the Git response."
		case .invalidFilePath:
			return "Choose a file inside the repository."
		case .fileUnavailable:
			return "Could not read this file."
		case .fileTooLarge:
			return "This file is too large to preview."
		}
	}
}
