import Foundation
import SharedRepositoryStateInterface

public protocol GitChangesRepository: Sendable {
	func requestStage(paths: [String], at repositoryURL: URL) async throws
	func requestUnstage(changes: [WorkingTreeChange], at repositoryURL: URL) async throws
	func requestUnstageFromAmend(changes: [GitAmendChange], at repositoryURL: URL) async throws
	func requestStage(path: String, at repositoryURL: URL) async throws
	func requestUnstage(change: WorkingTreeChange, at repositoryURL: URL) async throws
	func requestDiscardContext(for changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> GitDiscardContext
	func requestDiscard(_ context: GitDiscardContext, at repositoryURL: URL) async throws
	func requestUnstageFromAmend(change: GitAmendChange, at repositoryURL: URL) async throws
}
