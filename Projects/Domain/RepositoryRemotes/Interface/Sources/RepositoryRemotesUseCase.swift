import Foundation
import SharedRepositoryStateInterface

public protocol RepositoryRemotesUseCase: Sendable {
	func addRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func renameRemote(
		named name: String, to newName: String, expecting reviewed: GitRemote?, at repositoryURL: URL
	) async throws
		-> RepositorySnapshot
	func updateRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		expecting reviewed: GitRemote?, at repositoryURL: URL
	) async throws -> RepositorySnapshot
	func deleteRemote(named name: String, expecting reviewed: GitRemote?, at repositoryURL: URL)
		async throws
		-> RepositorySnapshot
}
