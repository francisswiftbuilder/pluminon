import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public struct ChangesDiffActions {
	public let didApplyMutation:
		@MainActor ([WorkingTreeChange], WorkingTreeChange, GitDiffSource) async -> Void
	public let didReceiveError: @MainActor (String) -> Void

	public init(
		didApplyMutation:
			@escaping @MainActor (
				[WorkingTreeChange], WorkingTreeChange, GitDiffSource
			) async -> Void,
		didReceiveError: @escaping @MainActor (String) -> Void
	) {
		self.didApplyMutation = didApplyMutation
		self.didReceiveError = didReceiveError
	}
}
