import CoreRepositoryDiff
import CoreRepositorySearch
import CoreRepositorySearchInterface
import CoreRepositoryUI
import DomainRepositoryConflictsInterface
import SharedGitDiffInterface
import SharedRepositoryStateInterface
import SwiftUI

public struct ConflictPreview: View {
	private let viewModel: ConflictViewModel
	@State private var searchModel = RepositorySearchViewModel()
	let repositoryURL: URL?
	let conflict: GitConflict

	public init(
		viewModel: ConflictViewModel,
		repositoryURL: URL?,
		conflict: GitConflict
	) {
		self.viewModel = viewModel
		self.repositoryURL = repositoryURL
		self.conflict = conflict
	}

	public var body: some View {
		conflictContent
			.safeAreaInset(edge: .top) {
				conflictHeader
			}
			.focusedSceneValue(\.repositoryFindActions, searchModel)
			.onAppear {
				searchModel.onAppear()
				updateSearchSources()
			}
			.onDisappear {
				searchModel.onDisappear()
			}
			.onChange(of: viewModel.content) { _, _ in updateSearchSources() }
	}

	private var conflictHeader: some View {
		VStack(spacing: 0) {
			HStack(spacing: 10) {
				Image(systemName: "exclamationmark.triangle.fill")
					.foregroundStyle(.orange)
					.accessibilityHidden(true)

				VStack(alignment: .leading, spacing: 2) {
					Text(URL(fileURLWithPath: conflict.path).lastPathComponent)
						.font(.subheadline.weight(.semibold))
						.lineLimit(1)
					Text(conflict.path)
						.font(.caption)
						.foregroundStyle(.secondary)
						.lineLimit(1)
				}

				Spacer(minLength: 12)

				Button("Mark Resolved") {
					viewModel.didMarkResolved(conflict)
				}
				.buttonStyle(.borderedProminent)
				.controlSize(.small)
				.disabled(viewModel.isLoading || viewModel.isLoadingContent)

				Menu("File Actions", systemImage: "ellipsis.circle") {
					Button(
						viewModel.fileActionTitle(conflict, .ours) + "…", systemImage: "arrow.down.doc",
						role: conflict.hasOurs ? nil : .destructive
					) {
						viewModel.didResolve(conflict, using: .ours)
					}
					.disabled(!viewModel.canResolveFile(conflict))
					Button(
						viewModel.fileActionTitle(conflict, .theirs) + "…", systemImage: "arrow.down.doc.fill",
						role: conflict.hasTheirs ? nil : .destructive
					) {
						viewModel.didResolve(conflict, using: .theirs)
					}
					.disabled(!viewModel.canResolveFile(conflict))
					Divider()
					Button("Open in Editor", systemImage: "square.and.pencil") {
						viewModel.didOpenInEditor(conflict)
					}
					.disabled(!canOpenInEditor)
				}
				.menuStyle(.borderlessButton)
				.fixedSize()
				.help("File Actions")
				.disabled(viewModel.isLoading || viewModel.isLoadingContent)
			}
			.padding(.horizontal, 12)
			.frame(minHeight: 52)
			.background(.bar)
			Divider()

			if let content = viewModel.content, !content.hunks.isEmpty || viewModel.resolvedHunkCount > 0
			{
				Text("\(viewModel.resolvedHunkCount) resolved · \(content.hunks.count) remaining")
					.font(.caption)
					.foregroundStyle(.secondary)
					.frame(maxWidth: .infinity, alignment: .leading)
					.padding(.horizontal, 12)
					.padding(.vertical, 6)
			}
			if searchModel.isPresented {
				RepositoryFindBar(model: searchModel, prompt: "Find in Conflict")
			}
		}
	}

	@ViewBuilder
	private var conflictContent: some View {
		if let content = viewModel.content {
			if content.isSubmodule {
				EmptyStateView(
					title: "Submodule Conflict",
					message: "Check out the desired commit in the submodule, then choose Mark Resolved.",
					systemImage: "arrow.triangle.branch"
				)
			} else if content.isPreviewLimited && content.hunks.isEmpty && content.workingTree == nil {
				EmptyStateView(
					title: "File Too Large to Preview",
					message: "Choose a version in File Actions or resolve the file in an editor.",
					systemImage: "doc.questionmark"
				)
			} else if DiffImageFileSupport.isSupported(path: conflict.path) {
				ImageDiffView(
					diff: GitImageDiff(
						before: content.currentData,
						after: content.incomingData
					),
					beforeTitle: viewModel.currentLabel,
					afterTitle: viewModel.incomingLabel
				)
			} else {
				ScrollView(.vertical) {
					LazyVStack(alignment: .leading, spacing: 12) {
						if content.hunks.isEmpty {
							if let result = content.workingTree {
								ConflictCodeSection(
									title: content.hasConflictMarkers
										? "Result · Review remaining markers" : "Result · Working Copy",
									content: result, filePath: conflict.path, searchText: searchModel.query,
									unavailableMessage: "Working copy unavailable")
								DisclosureGroup("Compare Original Versions") { fileComparison(content) }
							} else {
								fileComparison(content)
							}
						} else {
							ForEach(Array(content.hunks.enumerated()), id: \.element.id) { index, hunk in
								ConflictHunkView(
									hunk: hunk,
									position: index + 1,
									count: content.hunks.count,
									currentLabel: viewModel.currentLabel,
									incomingLabel: viewModel.incomingLabel,
									filePath: conflict.path,
									searchText: searchModel.query,
									isLoading: viewModel.isLoading || viewModel.isLoadingContent,
									onResolve: { resolution in
										viewModel.didResolve(
											hunk,
											in: conflict,
											using: resolution
										)
									}
								)
							}

							if let base = content.base {
								DisclosureGroup("Base Version") {
									ConflictCodeSection(
										title: "Base",
										content: base,
										filePath: conflict.path,
										searchText: searchModel.query,
										unavailableMessage: "Base unavailable"
									)
								}
							}
						}
					}
					.padding(12)
					.frame(maxWidth: .infinity, alignment: .leading)
				}
				.defaultScrollAnchor(.topLeading)
				.id(content.hunks.isEmpty)
			}
		} else if viewModel.isLoadingContent {
			LoadingStateView(title: "Loading Conflict")
		} else {
			EmptyStateView(
				title: "Preview Unavailable",
				message: "The file is binary or unavailable.",
				systemImage: "doc.questionmark"
			)
		}
	}

	private func fileComparison(_ content: GitConflictContent) -> some View {
		VStack(alignment: .leading, spacing: 12) {
			ConflictSideBySideComparison(
				currentLabel: viewModel.currentLabel,
				currentContent: content.current,
				incomingLabel: viewModel.incomingLabel,
				incomingContent: content.incoming,
				filePath: conflict.path,
				searchText: searchModel.query,
				currentUnavailableMessage: "File deleted in \(viewModel.currentLabel.lowercased())",
				incomingUnavailableMessage:
					"File deleted in \(viewModel.incomingLabel.lowercased())"
			)
		}
	}

	private var canOpenInEditor: Bool {
		guard let repositoryURL else { return false }
		return FileManager.default.fileExists(atPath: repositoryURL.appending(path: conflict.path).path)
	}

	private func updateSearchSources() {
		guard let content = viewModel.content else {
			searchModel.update(sources: [])
			return
		}
		var values: [String] = []
		if content.hunks.isEmpty {
			if let result = content.workingTree {
				values.append(result)
			} else {
				values.append(contentsOf: [content.current, content.incoming].compactMap { $0 })
			}
		} else {
			for hunk in content.hunks {
				values.append(hunk.current)
				values.append(hunk.incoming)
				if let base = hunk.base {
					values.append(base)
				}
			}
			if let base = content.base {
				values.append(base)
			}
		}
		searchModel.update(
			sources: values.enumerated().map {
				RepositorySearchSource(id: $0.offset, text: $0.element)
			}
		)
	}

}
