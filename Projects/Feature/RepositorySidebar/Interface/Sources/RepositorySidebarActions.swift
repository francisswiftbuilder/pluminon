public struct RepositorySidebarActions {
	public let select: @MainActor (RepositorySidebarSelection) -> Void
	public let createBranch: @MainActor () -> Void
	public let addRemote: @MainActor () -> Void
	public let isExpanded: @MainActor (RepositorySidebarGroupKind) -> Bool
	public let setExpanded: @MainActor (RepositorySidebarGroupKind, Bool) -> Void

	public init(
		select: @escaping @MainActor (RepositorySidebarSelection) -> Void,
		createBranch: @escaping @MainActor () -> Void, addRemote: @escaping @MainActor () -> Void,
		isExpanded: @escaping @MainActor (RepositorySidebarGroupKind) -> Bool,
		setExpanded: @escaping @MainActor (RepositorySidebarGroupKind, Bool) -> Void
	) {
		self.select = select
		self.createBranch = createBranch
		self.addRemote = addRemote
		self.isExpanded = isExpanded
		self.setExpanded = setExpanded
	}
}
