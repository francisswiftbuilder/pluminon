import DomainGitInterface
import FeatureRepositoryChanges
import FeatureRepositoryStashes
import Foundation

@MainActor
final class RepositoryWorkspaceOutput {
	weak var workspaceViewModel: WorkspaceViewModel?
	weak var navigation: WorkspaceNavigation?
	weak var changesViewModel: ChangesViewModel?
	weak var changesDiffViewModel: ChangesDiffViewModel?
	weak var conflictViewModel: ConflictViewModel?
	weak var stashesViewModel: StashesViewModel?

	var repositoryURL: URL? { workspaceViewModel?.repositoryURL }

	func didProduceSnapshot(_ snapshot: RepositorySnapshot) {
		workspaceViewModel?.didProduceSnapshot(snapshot)
	}

	func didReceiveError(_ message: String) {
		workspaceViewModel?.alertMessage = message
	}
}
