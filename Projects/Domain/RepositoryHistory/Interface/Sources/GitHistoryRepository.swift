import Foundation
import SharedRepositoryStateInterface

public protocol GitHistoryRepository: Sendable {
	func requestCommitHistory(at repositoryURL: URL, includingTags: Bool) async throws -> [GitCommit]
}
