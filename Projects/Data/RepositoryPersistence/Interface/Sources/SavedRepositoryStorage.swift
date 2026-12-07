import Foundation

public enum SavedRepositoryStorage: Sendable {
	case inMemory
	case directory(URL)
}
