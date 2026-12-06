import Foundation

public protocol GitRepositoryOpening: Sendable {
	func requestRepositoryRoot(at url: URL) async throws -> URL
	func requestCloneRepository(from remoteURL: String, into directoryURL: URL) async throws -> URL
}
