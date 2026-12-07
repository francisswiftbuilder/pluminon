import Foundation
import Observation
import SharedGitDiffInterface

@MainActor
@Observable
public final class WorkspaceDiffPreferences {
	public var options = GitDiffOptions()
	public var presentationMode: DiffPresentationMode = .unified

	public init() {}
}
