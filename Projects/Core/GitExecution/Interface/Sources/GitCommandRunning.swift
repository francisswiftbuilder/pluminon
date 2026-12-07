import Foundation

public protocol GitCommandRunning: Sendable {
	func run(
		arguments: [String],
		at repositoryURL: URL,
		standardInput: String?,
		environment: [String: String],
		acceptedTerminationStatuses: Set<Int32>,
		isNetworkOperation: Bool,
		allowsLFSDownloads: Bool,
		requiresSSHTrustScope: Bool,
		allowsUserInteraction: Bool,
		validatePreparedReferences: (@Sendable () async throws -> Void)?
	) async throws -> GitCommandResult
}

extension GitCommandRunning {
	public func requestRun(
		arguments: [String],
		at repositoryURL: URL,
		standardInput: String? = nil,
		environment: [String: String] = [:],
		acceptedTerminationStatuses: Set<Int32> = [0],
		isNetworkOperation: Bool = false,
		allowsLFSDownloads: Bool = false,
		requiresSSHTrustScope: Bool = false,
		allowsUserInteraction: Bool = true,
		validatePreparedReferences: (@Sendable () async throws -> Void)? = nil
	) async throws -> GitCommandResult {
		try await run(
			arguments: arguments, at: repositoryURL, standardInput: standardInput,
			environment: environment, acceptedTerminationStatuses: acceptedTerminationStatuses,
			isNetworkOperation: isNetworkOperation, allowsLFSDownloads: allowsLFSDownloads,
			requiresSSHTrustScope: requiresSSHTrustScope, allowsUserInteraction: allowsUserInteraction,
			validatePreparedReferences: validatePreparedReferences
		)
	}
}
