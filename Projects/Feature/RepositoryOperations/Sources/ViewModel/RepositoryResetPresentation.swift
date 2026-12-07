import DomainRepositoryOperationsInterface
import Foundation
import SharedRepositoryStateInterface

struct RepositoryResetPresentation: Identifiable {
	let id = UUID()
	let commit: GitCommit
	let repositoryURL: URL
	let context: GitResetContext
}
