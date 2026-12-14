struct CommitAvailability: Equatable {
	let hasStagedChanges: Bool
	let conflictCount: Int
	let hasCommits: Bool
	let isDetached: Bool

	static let empty = CommitAvailability(
		hasStagedChanges: false,
		conflictCount: 0,
		hasCommits: false,
		isDetached: false
	)
}
