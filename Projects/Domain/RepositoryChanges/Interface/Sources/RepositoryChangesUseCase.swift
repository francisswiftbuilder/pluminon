import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryChangesUseCase: Sendable {
	func stage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func unstage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func unstageFromAmend(_ changes: [GitAmendChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	func prepareDiscard(for changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> GitDiscardContext
	func discard(_ context: GitDiscardContext, at repositoryURL: URL) async throws
		-> RepositorySnapshot
}
