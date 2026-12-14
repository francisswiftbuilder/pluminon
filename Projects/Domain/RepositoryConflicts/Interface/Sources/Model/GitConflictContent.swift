import Foundation

public struct GitConflictContent: Hashable, Sendable {
	public let base: String?
	public let current: String?
	public let incoming: String?
	public let workingTree: String?
	public let hunks: [GitConflictHunk]
	public let baseData: Data?
	public let currentData: Data?
	public let incomingData: Data?
	public let workingTreeData: Data?
	public let indexEntries: String?
	public let largeWorkingTreeDigest: Data?
	private let markerLength: Int
	public let isPreviewLimited: Bool
	public let isSubmodule: Bool
	public let submoduleHead: String?

	public init(
		base: String?,
		current: String?,
		incoming: String?,
		workingTree: String?,
		hunks: [GitConflictHunk],
		baseData: Data? = nil,
		currentData: Data? = nil,
		incomingData: Data? = nil,
		workingTreeData: Data? = nil,
		indexEntries: String? = nil,
		largeWorkingTreeDigest: Data? = nil,
		markerLength: Int = 7,
		isPreviewLimited: Bool = false,
		isSubmodule: Bool = false,
		submoduleHead: String? = nil
	) {
		self.base = base
		self.current = current
		self.incoming = incoming
		self.workingTree = workingTree
		self.hunks = hunks
		self.baseData = baseData
		self.currentData = currentData
		self.incomingData = incomingData
		self.workingTreeData = workingTreeData
		self.indexEntries = indexEntries
		self.largeWorkingTreeDigest = largeWorkingTreeDigest
		self.markerLength = markerLength
		self.isPreviewLimited = isPreviewLimited
		self.isSubmodule = isSubmodule
		self.submoduleHead = submoduleHead
	}

	public var hasConflictMarkers: Bool {
		if !hunks.isEmpty { return true }
		guard let bytes = workingTreeData ?? workingTree.map({ Data($0.utf8) }) else { return false }
		let limit = max(1, min(7, markerLength))
		var atLineStart = true
		for index in bytes.indices {
			let byte = bytes[index]
			if atLineStart, byte == 60 || byte == 61 || byte == 62 || byte == 124,
				bytes.endIndex - index >= limit,
				bytes[index..<(index + limit)].allSatisfy({ $0 == byte })
			{
				return true
			}
			atLineStart = byte == 10 || byte == 13
		}
		return false
	}
}
