import Foundation

public enum SavedRepositoryStoreError: LocalizedError, Sendable {
	case bookmarkCreationFailed
	case bookmarkResolutionFailed
	case persistenceFailed

	public var errorDescription: String? {
		switch self {
		case .bookmarkCreationFailed:
			return "Could not save access to this repository."
		case .bookmarkResolutionFailed:
			return "Could not access the saved repository. Open its folder again."
		case .persistenceFailed:
			return "Could not save the repository list."
		}
	}
}
