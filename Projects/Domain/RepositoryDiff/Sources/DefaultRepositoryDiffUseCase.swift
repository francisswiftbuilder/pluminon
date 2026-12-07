import DomainRepositoryDiffInterface
import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

public struct DefaultRepositoryDiffUseCase: RepositoryDiffUseCase {
	private let repository: any GitDiffRepository

	public init(repository: any GitDiffRepository) {
		self.repository = repository
	}

	public func loadDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		try await repository.requestDiff(
			for: change,
			source: source,
			options: options,
			at: repositoryURL
		)
	}

	public func loadAmendDiff(
		for change: GitAmendChange,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		try await repository.requestAmendDiff(
			for: change,
			options: options,
			at: repositoryURL
		)
	}

	public func loadCommitDiff(
		for commit: GitCommit,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		try await repository.requestCommitDiff(
			for: commit,
			options: options,
			at: repositoryURL
		)
	}

	public func loadImageDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		try await repository.requestImageDiff(
			for: change,
			source: source,
			at: repositoryURL
		)
	}

	public func loadAmendImageDiff(
		for change: GitAmendChange,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		try await repository.requestAmendImageDiff(for: change, at: repositoryURL)
	}

	public func loadCommitImageDiff(
		for commit: GitCommit,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		try await repository.requestCommitImageDiff(
			for: commit,
			path: path,
			previousPath: previousPath,
			at: repositoryURL
		)
	}

	public func applyDiffLine(
		_ selection: GitDiffLineSelection,
		action: GitDiffLineAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		try await repository.requestApplyDiffLine(
			selection,
			action: action,
			for: change,
			expecting: expectedDiff,
			options: options,
			at: repositoryURL
		)
		return try await repository.requestWorkingTreeChanges(
			relatedTo: change,
			at: repositoryURL
		)
	}

	public func applyDiffHunk(
		_ selection: GitDiffHunkSelection,
		action: GitDiffHunkAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		try await repository.requestApplyDiffHunk(
			selection,
			action: action,
			for: change,
			expecting: expectedDiff,
			options: options,
			at: repositoryURL
		)
		return try await repository.requestWorkingTreeChanges(
			relatedTo: change,
			at: repositoryURL
		)
	}
}
