import Foundation

public struct GitCommandResult: Sendable {
	public init(
		terminationStatus: Int32, standardOutputData: Data, standardOutput: String,
		standardError: String, failureDescription: String?
	) {
		self.terminationStatus = terminationStatus
		self.standardOutputData = standardOutputData
		self.standardOutput = standardOutput
		self.standardError = standardError
		self.failureDescription = failureDescription
	}

	public let terminationStatus: Int32
	public let standardOutputData: Data
	public let standardOutput: String
	public let standardError: String
	public let failureDescription: String?
}
