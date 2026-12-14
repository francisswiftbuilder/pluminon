import DomainRepositoryChangesInterface
import DomainRepositoryCommitInterface
import DomainRepositoryDiffInterface
import Foundation
import SharedGitDiffInterface
import SharedRepositoryStateInterface

struct ChangesUseCaseStub: RepositoryChangesUseCase, RepositoryDiffUseCase, RepositoryCommitUseCase
{
	var diffOperation:
		@Sendable (WorkingTreeChange, GitDiffSource, GitDiffOptions, URL) async throws -> String = {
			_, _, _, _ in
			fatalError()
		}
	var commitRefreshFailure: String?
	var commitOperation:
		@Sendable (String, String, GitBranch?, URL) async throws -> RepositorySnapshot = {
			_, _, _, _ in
			fatalError()
		}
	var amendOperation: @Sendable (URL) async throws -> RepositorySnapshot = { _ in
		fatalError()
	}
	var stageOperation: @Sendable ([WorkingTreeChange], URL) async throws -> RepositorySnapshot = {
		_, _ in
		fatalError()
	}
	var unstageOperation: @Sendable ([WorkingTreeChange], URL) async throws -> RepositorySnapshot = {
		_, _ in
		fatalError()
	}
	var unstageAmendOperation: @Sendable ([GitAmendChange], URL) async throws -> RepositorySnapshot =
		{ _, _ in
			fatalError()
		}
	var hunkOperation:
		@Sendable (
			GitDiffHunkSelection, GitDiffHunkAction, WorkingTreeChange, String, GitDiffOptions, URL
		)
			async throws -> [WorkingTreeChange] = { _, _, _, _, _, _ in fatalError() }

	func loadDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		try await diffOperation(change, source, options, repositoryURL)
	}

	func loadAmendDiff(
		for change: GitAmendChange,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		fatalError()
	}

	func loadCommitDiff(
		for commit: GitCommit,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> String {
		fatalError()
	}

	func loadImageDiff(
		for change: WorkingTreeChange,
		source: GitDiffSource,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		fatalError()
	}

	func loadAmendImageDiff(
		for change: GitAmendChange,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		fatalError()
	}

	func loadCommitImageDiff(
		for commit: GitCommit,
		path: String,
		previousPath: String?,
		at repositoryURL: URL
	) async throws -> GitImageDiff {
		fatalError()
	}

	func stage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await stageOperation(changes, repositoryURL)
	}

	func unstage(_ changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await unstageOperation(changes, repositoryURL)
	}

	func unstageFromAmend(_ changes: [GitAmendChange], at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		try await unstageAmendOperation(changes, repositoryURL)
	}

	func applyDiffLine(
		_ selection: GitDiffLineSelection,
		action: GitDiffLineAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		fatalError()
	}

	func applyDiffHunk(
		_ selection: GitDiffHunkSelection,
		action: GitDiffHunkAction,
		for change: WorkingTreeChange,
		expecting expectedDiff: String,
		options: GitDiffOptions,
		at repositoryURL: URL
	) async throws -> [WorkingTreeChange] {
		try await hunkOperation(selection, action, change, expectedDiff, options, repositoryURL)
	}

	func prepareDiscard(for changes: [WorkingTreeChange], at repositoryURL: URL) async throws
		-> GitDiscardContext
	{
		GitDiscardContext(changes: changes, fingerprint: [])
	}

	func discard(_ context: GitDiscardContext, at repositoryURL: URL) async throws
		-> RepositorySnapshot
	{
		fatalError()
	}

	func commit(
		subject: String,
		body: String,
		amending branch: GitBranch?,
		review: RepositorySnapshot.CommitReview?, at repositoryURL: URL
	) async throws -> RepositoryReferenceMutationResult {
		if let commitRefreshFailure {
			return RepositoryReferenceMutationResult(snapshot: nil, message: commitRefreshFailure)
		}
		return RepositoryReferenceMutationResult(
			snapshot: try await commitOperation(subject, body, branch, repositoryURL))
	}

	func amendWithoutEditingMessage(
		expecting branch: GitBranch, review: RepositorySnapshot.CommitReview?, at repositoryURL: URL
	) async throws
		-> RepositoryReferenceMutationResult
	{
		RepositoryReferenceMutationResult(snapshot: try await amendOperation(repositoryURL))
	}
}
