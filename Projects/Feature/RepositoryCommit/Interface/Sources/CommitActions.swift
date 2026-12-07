import Foundation
import SharedRepositoryStateInterface

public struct CommitActions {
	public let didProduceSnapshot: @MainActor (RepositorySnapshot) -> Void
	public let didReceiveError: @MainActor (String) -> Void
	public let didChangeAmendingCommit: @MainActor (Bool) -> Void

	public init(
		didProduceSnapshot: @escaping @MainActor (RepositorySnapshot) -> Void,
		didReceiveError: @escaping @MainActor (String) -> Void,
		didChangeAmendingCommit: @escaping @MainActor (Bool) -> Void
	) {
		self.didProduceSnapshot = didProduceSnapshot
		self.didReceiveError = didReceiveError
		self.didChangeAmendingCommit = didChangeAmendingCommit
	}
}
