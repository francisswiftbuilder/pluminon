import Foundation

public protocol GitCommandRunning: Sendable {
	func withSelectedAccount<Value: Sendable>(
		_ operation: @Sendable () async throws -> Value
	) async throws -> Value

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
	public func withSelectedAccount<Value: Sendable>(
		_ operation: @Sendable () async throws -> Value
	) async throws -> Value {
		try await operation()
	}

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
