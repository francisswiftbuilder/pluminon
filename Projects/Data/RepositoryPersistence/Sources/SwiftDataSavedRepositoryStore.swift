import DataRepositoryPersistenceInterface
import DomainRepositoryTabsInterface
import Foundation
import SwiftData

@MainActor
public final class SwiftDataSavedRepositoryStore: SavedRepositoryStore {
	private let container: ModelContainer
	private var context: ModelContext
	private var accessedURLs: [UUID: URL] = [:]
	private var resourceIdentifiers: [UUID: NSObject] = [:]

	public convenience init(storage: SavedRepositoryStorage) throws {
		do {
			let configuration: ModelConfiguration
			switch storage {
			case .inMemory:
				configuration = ModelConfiguration("Pluminon", isStoredInMemoryOnly: true)
			case .directory(let directory):
				try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
				configuration = ModelConfiguration(
					"Pluminon", url: directory.appending(path: "Repositories.store"))
			}
			let container = try ModelContainer(
				for: SavedRepositoryRecord.self,
				configurations: configuration
			)
			self.init(container: container)
		} catch {
			throw SavedRepositoryStoreError.persistenceFailed
		}
	}

	init(container: ModelContainer) {
		self.container = container
		context = Self.makeContext(container)
	}

	deinit {
		for url in accessedURLs.values {
			url.stopAccessingSecurityScopedResource()
		}
	}

	public func requestRepositories() throws -> [SavedRepository] {
		let records = try requestRecords()
		var occupiedPaths = Set(records.map(\.path))
		let repositories = records.map {
			requestResolveRepository($0, occupiedPaths: &occupiedPaths)
		}
		if context.hasChanges {
			do {
				try context.save()
			} catch {
				discardUnsavedChanges()
			}
		}
		return repositories
	}

	public func requestSaveRepository(at url: URL) throws -> SavedRepository {
		let standardizedURL = url.standardizedFileURL
		let bookmarkData = try requestBookmarkData(for: standardizedURL)
		let records = try requestRecords()
		let resourceIdentifier = requestResourceIdentifier(for: standardizedURL)
		let record: SavedRepositoryRecord
		if let existingRecord = records.first(where: { record in
			if let existingIdentifier = resourceIdentifiers[record.id], let resourceIdentifier {
				return existingIdentifier.isEqual(resourceIdentifier)
			}
			let resolvedURL =
				requestBookmarkedURL(for: record)?.url
				?? URL(fileURLWithPath: record.path, isDirectory: true).standardizedFileURL
			return resolvedURL == standardizedURL
		}) {
			if records.contains(where: { $0.id != existingRecord.id && $0.path == standardizedURL.path })
				== false
			{
				existingRecord.path = standardizedURL.path
			}
			existingRecord.name = standardizedURL.lastPathComponent
			existingRecord.bookmarkData = bookmarkData
			record = existingRecord
		} else {
			guard records.contains(where: { $0.path == standardizedURL.path }) == false else {
				throw SavedRepositoryStoreError.bookmarkResolutionFailed
			}
			record = SavedRepositoryRecord(
				id: UUID(),
				path: standardizedURL.path,
				name: standardizedURL.lastPathComponent,
				bookmarkData: bookmarkData,
				position: (records.map(\.position).max() ?? -1) + 1,
				isSelected: false
			)
			context.insert(record)
		}

		try requestSaveContext()
		resourceIdentifiers[record.id] = resourceIdentifier
		var occupiedPaths = Set(records.map(\.path))
		return requestResolveRepository(record, occupiedPaths: &occupiedPaths)
	}

	public func requestRemoveRepository(id: UUID, selecting selectedRepositoryID: UUID?) throws {
		let records = try requestRecords()
		guard let record = records.first(where: { $0.id == id }) else { return }
		context.delete(record)
		for remainingRecord in records where remainingRecord.id != id {
			remainingRecord.isSelected = remainingRecord.id == selectedRepositoryID
		}
		try requestSaveContext()
		resourceIdentifiers.removeValue(forKey: id)
		if let url = accessedURLs.removeValue(forKey: id) {
			url.stopAccessingSecurityScopedResource()
		}
	}

	public func requestSelectRepository(id: UUID?) throws {
		let records = try requestRecords()
		if let id, !records.contains(where: { $0.id == id }) { return }
		for record in records {
			record.isSelected = record.id == id
		}
		try requestSaveContext()
	}

	private func requestRecords() throws -> [SavedRepositoryRecord] {
		do {
			return try context.fetch(
				FetchDescriptor<SavedRepositoryRecord>(
					sortBy: [SortDescriptor(\.position)]
				)
			)
		} catch {
			throw SavedRepositoryStoreError.persistenceFailed
		}
	}

	private func requestResolveRepository(
		_ record: SavedRepositoryRecord,
		occupiedPaths: inout Set<String>
	) -> SavedRepository {
		let resolution = requestBookmarkedURL(for: record)
		let storedURL = URL(fileURLWithPath: record.path, isDirectory: true).standardizedFileURL
		let url = resolution?.url ?? storedURL
		let identifier = requestResourceIdentifier(for: url)
		let matchesIdentity =
			if let previous = resourceIdentifiers[record.id], let identifier {
				previous.isEqual(identifier)
			} else {
				true
			}
		var isAvailable = false
		if matchesIdentity, requestIsDirectory(at: url) {
			if accessedURLs[record.id] != url, url.startAccessingSecurityScopedResource() {
				accessedURLs[record.id]?.stopAccessingSecurityScopedResource()
				accessedURLs[record.id] = url
			}
			// A disconnected volume can leave an existing, empty mount directory at the saved path.
			isAvailable = FileManager.default.fileExists(atPath: url.appending(path: ".git").path)
			if resolution != nil || isAvailable {
				if let identifier { resourceIdentifiers[record.id] = identifier }
				if record.path != url.path, !occupiedPaths.contains(url.path) {
					occupiedPaths.insert(url.path)
					record.path = url.path
				}
				if record.name != url.lastPathComponent { record.name = url.lastPathComponent }
			}
			if isAvailable, resolution == nil || resolution?.isStale == true,
				let bookmarkData = try? requestBookmarkData(for: url)
			{
				record.bookmarkData = bookmarkData
			}
		}
		if !isAvailable {
			accessedURLs.removeValue(forKey: record.id)?.stopAccessingSecurityScopedResource()
		}

		return SavedRepository(
			id: record.id,
			name: record.name,
			url: matchesIdentity ? url : storedURL,
			position: record.position,
			isSelected: record.isSelected,
			isAvailable: isAvailable
		)
	}

	private func requestBookmarkedURL(
		for record: SavedRepositoryRecord
	) -> (url: URL, isStale: Bool)? {
		if let resolution = requestResolveBookmark(
			data: record.bookmarkData,
			options: .withSecurityScope
		), requestIsDirectory(at: resolution.url) {
			return resolution
		}

		if let resolution = requestResolveBookmark(
			data: record.bookmarkData,
			options: []
		), requestIsDirectory(at: resolution.url) {
			return resolution
		}

		return nil
	}

	private func requestResolveBookmark(
		data: Data,
		options: URL.BookmarkResolutionOptions
	) -> (url: URL, isStale: Bool)? {
		var isStale = false

		guard
			let url = try? URL(
				resolvingBookmarkData: data,
				options: options.union([.withoutMounting, .withoutUI]),
				relativeTo: nil,
				bookmarkDataIsStale: &isStale
			)
		else {
			return nil
		}

		return (url.standardizedFileURL, isStale)
	}

	private func requestBookmarkData(for url: URL) throws -> Data {
		if let bookmarkData = try? url.bookmarkData(
			options: .withSecurityScope,
			includingResourceValuesForKeys: nil,
			relativeTo: nil
		) {
			return bookmarkData
		}

		if let bookmarkData = try? url.bookmarkData(
			options: [],
			includingResourceValuesForKeys: nil,
			relativeTo: nil
		) {
			return bookmarkData
		}

		throw SavedRepositoryStoreError.bookmarkCreationFailed
	}

	private func requestIsDirectory(at url: URL) -> Bool {
		var isDirectory: ObjCBool = false
		return FileManager.default.fileExists(
			atPath: url.path,
			isDirectory: &isDirectory
		) && isDirectory.boolValue
	}

	private func requestResourceIdentifier(for url: URL) -> NSObject? {
		let values = try? url.resourceValues(forKeys: [.fileResourceIdentifierKey])
		return values?.fileResourceIdentifier as? NSObject
	}

	private static func makeContext(_ container: ModelContainer) -> ModelContext {
		let context = ModelContext(container)
		context.autosaveEnabled = false
		return context
	}

	private func discardUnsavedChanges() {
		context = Self.makeContext(container)
	}

	private func requestSaveContext() throws {
		do {
			try context.save()
		} catch {
			discardUnsavedChanges()
			throw SavedRepositoryStoreError.persistenceFailed
		}
	}
}
