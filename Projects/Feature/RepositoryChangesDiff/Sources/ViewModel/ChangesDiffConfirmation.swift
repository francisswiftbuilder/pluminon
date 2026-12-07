import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public struct ChangesDiffConfirmation {
	let selection: GitDiffHunkSelection
	let change: WorkingTreeChange
	let options: GitDiffOptions
	let expectedDiff: String
	let repositoryURL: URL

	public var title: String {
		let fileName = URL(fileURLWithPath: change.path).lastPathComponent
		return "Discard Hunk in \(fileName)"
	}

	public var message: String {
		"The changes in this hunk will be permanently discarded from the working file."
	}

	public var actionTitle: String {
		"Discard Hunk"
	}
}
