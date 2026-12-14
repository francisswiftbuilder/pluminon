import Foundation
import SharedRepositoryStateInterface

public protocol GitRemotesRepository: Sendable {
	func requestAddRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		at repositoryURL: URL
	) async throws
	func requestRenameRemote(
		named name: String, to newName: String, expecting reviewed: GitRemote?, at repositoryURL: URL)
		async throws
	func requestUpdateRemote(
		named name: String,
		fetchURL: String,
		pushURL: String?,
		expecting reviewed: GitRemote?, at repositoryURL: URL
	) async throws
	func requestDeleteRemote(
		named name: String, expecting reviewed: GitRemote?, at repositoryURL: URL) async throws
}
