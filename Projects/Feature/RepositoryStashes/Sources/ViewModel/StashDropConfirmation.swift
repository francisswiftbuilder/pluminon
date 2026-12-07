import Foundation
import SharedRepositoryStateInterface

struct StashDropConfirmation: Equatable {
	let stash: GitStash
	let repositoryURL: URL
}
