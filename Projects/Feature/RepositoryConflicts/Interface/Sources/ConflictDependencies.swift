import DomainRepositoryConflictsInterface
import DomainRepositoryContentInterface
import Foundation

public struct ConflictDependencies {
	public let contentUseCase: any RepositoryContentUseCase
	public let operationsUseCase: any RepositoryConflictsUseCase
	public let openExternalEditor: (@MainActor (URL, String?) throws -> Void)?
	public let repositoryURL: @MainActor () -> URL?
	public let externalEditorBundleIdentifier: @MainActor () -> String?

	public init(
		contentUseCase: any RepositoryContentUseCase,
		operationsUseCase: any RepositoryConflictsUseCase,
		openExternalEditor: (@MainActor (URL, String?) throws -> Void)?,
		repositoryURL: @escaping @MainActor () -> URL?,
		externalEditorBundleIdentifier: @escaping @MainActor () -> String?
	) {
		self.contentUseCase = contentUseCase
		self.operationsUseCase = operationsUseCase
		self.openExternalEditor = openExternalEditor
		self.repositoryURL = repositoryURL
		self.externalEditorBundleIdentifier = externalEditorBundleIdentifier
	}
}
