import DomainRepositoryTabsInterface
import Foundation

@MainActor
public final class DefaultRepositoryTabsUseCase: RepositoryTabsUseCase {
	private let openRepositoryRoot: @Sendable (URL) async throws -> URL
	private let cloneIntoDirectory: @Sendable (String, URL) async throws -> URL
	private let store: any SavedRepositoryStore

	public init(
		store: any SavedRepositoryStore,
		openRepositoryRoot: @escaping @Sendable (URL) async throws -> URL,
		cloneIntoDirectory: @escaping @Sendable (String, URL) async throws -> URL
	) {
		self.openRepositoryRoot = openRepositoryRoot
		self.cloneIntoDirectory = cloneIntoDirectory
		self.store = store
	}

	public func loadTabs() throws -> RepositoryTabsSnapshot {
		var repositories = try store.requestRepositories()
		let selectedRepositoryID = preferredAvailableRepository(in: repositories)?.id
		if selectedRepositoryID != nil, repositories.contains(where: { $0.isSelected }) == false {
			try store.requestSelectRepository(id: selectedRepositoryID)
			repositories = try store.requestRepositories()
		}
		return RepositoryTabsSnapshot(
			repositories: repositories,
			selectedRepositoryID: selectedRepositoryID
		)
	}

	public func openRepository(at url: URL) async throws -> SavedRepository {
		try await withSecurityScopedAccess(to: url) {
			let rootURL = try await openRepositoryRoot(url)
			try Task.checkCancellation()
			return try saveAndSelectRepository(at: rootURL)
		}
	}

	public func cloneRepository(from remoteURL: String, into directoryURL: URL) async throws
		-> SavedRepository
	{
		try await withSecurityScopedAccess(to: directoryURL) {
			let repositoryURL = try await cloneIntoDirectory(remoteURL, directoryURL)
			try Task.checkCancellation()
			return try saveAndSelectRepository(at: repositoryURL)
		}
	}

	public func selectRepository(id: SavedRepository.ID) throws {
		guard try store.requestRepositories().contains(where: { $0.id == id }) else { return }
		try store.requestSelectRepository(id: id)
	}

	public func removeRepository(id: SavedRepository.ID) throws -> RepositoryTabsSnapshot {
		let repositories = try store.requestRepositories()
		guard let removedIndex = repositories.firstIndex(where: { $0.id == id }) else {
			return try loadTabs()
		}
		let wasSelected = repositories[removedIndex].isSelected
		let remainingRepositories = repositories.filter { $0.id != id }
		let selectedRepositoryID: SavedRepository.ID?
		if wasSelected {
			selectedRepositoryID =
				remainingRepositories.dropFirst(removedIndex).first(where: \.isAvailable)?.id
				?? remainingRepositories.prefix(removedIndex).last(where: \.isAvailable)?.id
		} else {
			selectedRepositoryID = preferredAvailableRepository(in: remainingRepositories)?.id
		}
		try store.requestRemoveRepository(id: id, selecting: selectedRepositoryID)
		return RepositoryTabsSnapshot(
			repositories: try store.requestRepositories(),
			selectedRepositoryID: selectedRepositoryID
		)
	}

	private func preferredAvailableRepository(in repositories: [SavedRepository]) -> SavedRepository?
	{
		repositories.first(where: { $0.isSelected && $0.isAvailable })
			?? repositories.first(where: \.isAvailable)
	}

	private func saveAndSelectRepository(at url: URL) throws -> SavedRepository {
		let savedRepository = try store.requestSaveRepository(at: url)
		try store.requestSelectRepository(id: savedRepository.id)
		return savedRepository
	}

	private func withSecurityScopedAccess<Value>(
		to url: URL,
		operation: () async throws -> Value
	) async rethrows -> Value {
		let didAccessResource = url.startAccessingSecurityScopedResource()
		defer {
			if didAccessResource {
				url.stopAccessingSecurityScopedResource()
			}
		}
		return try await operation()
	}
}
