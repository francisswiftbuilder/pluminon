import SharedGitDiffInterface

@MainActor
public protocol DiffSearchState: AnyObject {
	var query: String { get }
	var isPresented: Bool { get }
	var currentMatchID: String? { get }
	var currentSourceID: Int? { get }
	func activeRange(for sourceID: Int) -> DiffTextRange?
	func update(sources: [RepositorySearchSource])
}
