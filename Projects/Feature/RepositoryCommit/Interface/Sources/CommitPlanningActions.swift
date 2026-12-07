import SharedRepositoryStateInterface

public struct CommitPlanningActions {
	public let isCommitting: @MainActor () -> Bool
	public let apply: @MainActor (RepositorySnapshot) -> Void
	public let onDisappear: @MainActor () -> Void

	public init(
		isCommitting: @escaping @MainActor () -> Bool,
		apply: @escaping @MainActor (RepositorySnapshot) -> Void,
		onDisappear: @escaping @MainActor () -> Void
	) {
		self.isCommitting = isCommitting
		self.apply = apply
		self.onDisappear = onDisappear
	}
}
