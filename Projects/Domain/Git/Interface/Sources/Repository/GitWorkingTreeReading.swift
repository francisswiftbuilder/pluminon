import Foundation

public protocol GitWorkingTreeReading: Sendable {
	func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange]
	func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange]
}

extension GitWorkingTreeReading {
	public func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		let relatedPaths = Set([change.path, change.previousPath].compactMap { $0 })
		return try await requestWorkingTreeChanges(at: repositoryURL).filter { candidate in
			let candidatePaths = Set([candidate.path, candidate.previousPath].compactMap { $0 })
			return !relatedPaths.isDisjoint(with: candidatePaths)
		}
	}
}
