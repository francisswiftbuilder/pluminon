import Foundation

public protocol GitReferenceReading: Sendable {
	func requestBranches(at repositoryURL: URL) async throws -> [GitBranch]
	func requestRemotes(at repositoryURL: URL) async throws -> [GitRemote]
	func requestTags(at repositoryURL: URL) async throws -> [GitTag]
}
