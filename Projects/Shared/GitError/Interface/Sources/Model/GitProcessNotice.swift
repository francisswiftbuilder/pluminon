import Foundation

public enum GitProcessNotice: Hashable, Sendable {
	case credentialPersistenceFailed(diagnostic: String)

	public var message: String {
		switch self {
		case .credentialPersistenceFailed(let diagnostic):
			return "Git finished, but the credentials could not be saved to Keychain. "
				+ "You may need to sign in again. "
				+ "Review your credentials in Settings → Accounts. (\(diagnostic))"
		}
	}
}
