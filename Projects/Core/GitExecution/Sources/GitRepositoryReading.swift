import CoreGitExecutionInterface
import Foundation
import SharedGitDiffInterface
import SharedGitErrorInterface
import SharedRepositoryStateInterface

extension GitCommandResult {
	public func validatedOutput() throws -> String {
		guard standardOutputData.elementsEqual(standardOutput.utf8) else {
			throw GitRepositoryError.commandFailed(
				"Git returned non-UTF-8 content. Partial changes cannot be applied safely. Stage the whole file instead."
			)
		}
		return standardOutput
	}
}

extension GitRepositoryCommands {
	public func diffOptionArguments(_ options: GitDiffOptions) -> [String] {
		var arguments = [
			"--default-prefix", "--no-ext-diff", "--no-textconv",
			"--unified=\(options.contextLineCount ?? 999_999)",
		]
		if options.ignoresWhitespace {
			arguments.append("--ignore-all-space")
		}
		return arguments
	}

	public func requestRepositoryRoot(at url: URL) async throws -> URL {
		try await worktree.requestRepositoryRoot(at: url)
	}

	public func requestWorkingTreeChanges(at repositoryURL: URL) async throws -> [WorkingTreeChange] {
		try await requestWorkingTreeChanges(paths: [], at: repositoryURL)
	}

	public func requestWorkingTreeChanges(
		relatedTo change: WorkingTreeChange,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		let paths = [change.path, change.previousPath].compactMap { $0 }
		return try await requestWorkingTreeChanges(paths: paths, at: repositoryURL)
	}

	private func requestWorkingTreeChanges(
		paths: [String],
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		var arguments = [
			"--literal-pathspecs", "status",
			"--porcelain=v1",
			"-z",
			"--untracked-files=all",
		]
		if !paths.isEmpty {
			arguments.append("--")
			arguments.append(contentsOf: paths)
		}
		let result = try await runner.requestRun(
			arguments: arguments,
			at: repositoryURL,
			environment: ["GIT_OPTIONAL_LOCKS": "0"]
		)
		return GitOutputParser.parseWorkingTreeChanges(try result.validatedOutput()).map { change in
			guard
				change.indexState == .deleted,
				change.workingTreeState == .unchanged,
				FileManager.default.fileExists(
					atPath: repositoryURL.appending(path: change.path).path
				)
			else { return change }

			return WorkingTreeChange(
				path: change.path,
				previousPath: change.previousPath,
				indexState: change.indexState,
				workingTreeState: .untracked
			)
		}
	}

	public func requestBranches(at repositoryURL: URL) async throws -> [GitBranch] {
		let format =
			"%(refname:lstrip=2)\t%(objectname:short)\t%(HEAD)\t%(upstream:lstrip=2)\t"
			+ "%(upstream:track,nobracket)\t%(objectname)\t%(push:remotename)\t"
			+ "%(upstream:remotename)\t%(upstream:remoteref)\t%(upstream)"
		let result = try await runner.requestRun(
			arguments: ["for-each-ref", "--sort=-committerdate", "--format=\(format)", "refs/heads"],
			at: repositoryURL
		)
		var trackingReference: Substring?
		for record in result.standardOutput.split(whereSeparator: \.isNewline) {
			let fields = record.split(separator: "\t", omittingEmptySubsequences: false)
			if fields.count == 10, fields[2] == "*" {
				trackingReference = fields[9]
				break
			}
		}
		var customUpstreamHash: String?
		if let trackingReference, trackingReference.hasPrefix("refs/"),
			!trackingReference.hasPrefix("refs/remotes/")
		{
			let tracking = try await runner.requestRun(
				arguments: ["rev-parse", "--verify", "--quiet", "\(trackingReference)^{commit}"],
				at: repositoryURL, acceptedTerminationStatuses: [0, 1])
			let hash = tracking.standardOutput.trimmingCharacters(in: .newlines)
			if !hash.isEmpty { customUpstreamHash = hash }
		}
		return GitOutputParser.parseBranches(
			result.standardOutput, currentCustomUpstreamHash: customUpstreamHash)
	}

	public func requestOperationState(at repositoryURL: URL) async throws -> RepositoryOperationState
	{
		try await worktree.requestOperationState(at: repositoryURL)
	}

	public func requestRemotes(at repositoryURL: URL) async throws -> [GitRemote] {
		let commonDirectory = try await requestCommonGitDirectory(at: repositoryURL)
		let configuration = try await requestRemoteConfigurationOutput(at: repositoryURL)
		let remotes = GitOutputParser.parseRemotes(configuration)
		let refspecs = GitFetchRefspec.parseConfiguration(configuration)
		let branchFormat =
			"%(refname)\t%(objectname:short)\t%(objectname)\t%(symref)"
		let branchResult = try await runner.requestRun(
			arguments: [
				"for-each-ref",
				"--sort=-committerdate",
				"--format=\(branchFormat)",
				"refs/remotes",
			],
			at: repositoryURL
		)
		let branches = GitOutputParser.parseRemoteBranches(
			branchResult.standardOutput, remoteNames: remotes.map(\.name), refspecs: refspecs)

		var result: [GitRemote] = []
		for remote in remotes {
			let fetchURLs = try await requestRemoteURLs(
				named: remote.name, usesPushURL: false, at: repositoryURL)
			let status = await GitRemoteFetchState.shared.status(
				in: commonDirectory, remote: remote.name, url: fetchURLs.first)
			let urls = try await requestRemoteURLs(
				named: remote.name, usesPushURL: true, at: repositoryURL)
			let safeURLs =
				urls.contains(where: GitRemoteURLValidator.containsEmbeddedCredential) ? [] : urls
			let remoteBranches = branches.filter { $0.remoteName == remote.name }.map { branch in
				GitRemoteBranch(
					name: branch.name, fullName: branch.fullName, remoteName: branch.remoteName,
					shortHash: branch.shortHash, hash: branch.hash, pushURLs: safeURLs,
					remoteReference: branch.remoteReference)
			}
			result.append(
				GitRemote(
					name: remote.name,
					fetchURLs: remote.fetchURLs,
					pushURLs: remote.pushURLs,
					branches: remoteBranches,
					effectivePushURLs: safeURLs, lastFetchedAt: status.0, fetchError: status.1))
		}
		return result
	}

	public func requestTags(at repositoryURL: URL) async throws -> [GitTag] {
		let format =
			"%(refname:lstrip=2)\t%(objectname:short)\t%(*objectname)\t%(objectname)\t%(creatordate:iso8601)\t%(subject)"
		let result = try await runner.requestRun(
			arguments: ["for-each-ref", "--sort=-creatordate", "--format=\(format)", "refs/tags"],
			at: repositoryURL
		)
		return GitOutputParser.parseTags(result.standardOutput)
	}

	public func requestStashes(at repositoryURL: URL) async throws -> [GitStash] {
		let format = "%gd%x1f%H%x1f%gs%x1f%ci%x1e"
		let result = try await runner.requestRun(
			arguments: ["stash", "list", "--no-show-signature", "--no-notes", "--format=\(format)"],
			at: repositoryURL
		)
		return GitOutputParser.parseStashes(result.standardOutput)
	}

	public func requestFileContents(at path: String, in repositoryURL: URL) async throws -> Data {
		let task = Task.detached(priority: .userInitiated) {
			try Task.checkCancellation()

			let rootURL = repositoryURL.standardizedFileURL.resolvingSymlinksInPath()
			let fileURL =
				repositoryURL
				.appending(path: path)
				.standardizedFileURL
				.resolvingSymlinksInPath()
			let rootPath = rootURL.path
			guard fileURL.path.hasPrefix(rootPath + "/") else {
				throw GitRepositoryError.invalidFilePath
			}

			let values: URLResourceValues
			do {
				values = try fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
			} catch {
				throw GitRepositoryError.fileUnavailable
			}

			guard values.isRegularFile == true, let byteCount = values.fileSize else {
				throw GitRepositoryError.fileUnavailable
			}
			guard byteCount <= Self.maximumPreviewByteCount else {
				throw GitRepositoryError.fileTooLarge
			}

			do {
				let data = try Data(contentsOf: fileURL)
				try Task.checkCancellation()
				return data
			} catch is CancellationError {
				throw CancellationError()
			} catch {
				throw GitRepositoryError.fileUnavailable
			}
		}

		return try await withTaskCancellationHandler {
			try await task.value
		} onCancel: {
			task.cancel()
		}
	}

	public func requestAmendBase(at repositoryURL: URL) async throws -> String? {
		let head = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--quiet", "HEAD"],
			at: repositoryURL,
			acceptedTerminationStatuses: [0, 1]
		)
		guard !head.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
			return nil
		}

		let parent = try await runner.requestRun(
			arguments: ["rev-parse", "--verify", "--quiet", "HEAD^"],
			at: repositoryURL,
			acceptedTerminationStatuses: [0, 1]
		)
		let parentHash = parent.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
		guard parentHash.isEmpty else { return parentHash }

		let emptyTree = try await runner.requestRun(
			arguments: ["hash-object", "-t", "tree", "--stdin"],
			at: repositoryURL,
			standardInput: ""
		)
		return emptyTree.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
	}

	public func requestBlobData(
		revision: String?,
		path: String,
		at repositoryURL: URL
	) async throws -> Data? {
		guard let revision else { return nil }
		let object = revision.isEmpty ? ":\(path)" : "\(revision):\(path)"
		guard
			let sizeResult = try? await runner.requestRun(
				arguments: ["cat-file", "-s", object],
				at: repositoryURL
			),
			let byteCount = Int(
				sizeResult.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
			)
		else { return nil }
		guard byteCount <= Self.maximumPreviewByteCount else {
			throw GitRepositoryError.fileTooLarge
		}
		let result = try await runner.requestRun(
			arguments: ["show", object],
			at: repositoryURL
		)
		guard result.standardOutputData.count <= Self.maximumPreviewByteCount else {
			throw GitRepositoryError.fileTooLarge
		}
		return result.standardOutputData
	}
}
