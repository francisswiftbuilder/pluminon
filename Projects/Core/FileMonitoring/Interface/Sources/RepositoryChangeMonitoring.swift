import Foundation

public protocol RepositoryChangeMonitoring {
	static func events(at repositoryURL: URL) -> AsyncStream<[String]>
	static func gitDirectories(at repositoryURL: URL) -> [URL]
}
