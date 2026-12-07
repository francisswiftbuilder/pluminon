import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryContentUseCase: Sendable {
	func loadSnapshot(at repositoryURL: URL) async throws -> RepositorySnapshot
	func refreshWorkingTree(in snapshot: RepositorySnapshot, at repositoryURL: URL) async throws
		-> RepositorySnapshot
}

extension RepositoryContentUseCase {
	public func refreshWorkingTree(in snapshot: RepositorySnapshot, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
	{
		try await loadSnapshot(at: repositoryURL)
	}
}
