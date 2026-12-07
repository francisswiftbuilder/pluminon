import Foundation
import SharedRepositoryStateInterface

public struct RepositorySyncActions {
	public let didProduceSnapshot: @MainActor (RepositorySnapshot) -> Void
	public let didReceiveError: @MainActor (String) -> Void
	public let didFetchAutomatically: @MainActor () -> Void

	public init(
		didProduceSnapshot: @escaping @MainActor (RepositorySnapshot) -> Void,
		didReceiveError: @escaping @MainActor (String) -> Void,
		didFetchAutomatically: @escaping @MainActor () -> Void = {}
	) {
		self.didProduceSnapshot = didProduceSnapshot
		self.didReceiveError = didReceiveError
		self.didFetchAutomatically = didFetchAutomatically
	}
}
