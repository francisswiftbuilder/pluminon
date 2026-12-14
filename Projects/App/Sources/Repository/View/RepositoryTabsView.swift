import FeatureGitAccount
import FeatureRepositoryWelcomeInterface
import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct RepositoryTabsView: View {
	@Environment(\.windowTabCoordinator) private var coordinator
	@Bindable var viewModel: RepositoryTabsViewModel
	let accountViewModel: GitAccountViewModel
	let windowViewModel: RepositoryWindowViewModel
	@Binding var repositoryID: RepositoryTab.ID?
	@State private var browserSource: RepositoryWelcomeSource? = .remote
	@State private var columnVisibility: NavigationSplitViewVisibility = .automatic
	@State private var restoreSidebar = false
	@State private var savedRepositoryAlert: String?

	var body: some View {
		let workspaceToolbar = repositoryWorkspaceToolbar
		let title = repositoryTab?.repository.name ?? "New Tab"
		let activityDescription = workspaceToolbar?.activityDescription

		NavigationSplitView(columnVisibility: $columnVisibility) {
			sidebar
				.navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 300)
		} detail: {
			if let repositoryTab {
				WorkspaceView(workspace: repositoryTab.workspace)
			} else {
				RepositoryWelcomeView(
					source: browserSource ?? .remote,
					accountViewModel: accountViewModel,
					repositories: viewModel.tabs.map(\.repository),
					isWorking: viewModel.isAddingRepository,
					onOpenRepository: presentRepositoryImporter,
					onOpenSavedRepository: openSavedRepository,
					onRemoveSavedRepository: removeSavedRepository,
					onCloneRepository: windowViewModel.didPresentCloneDestinationImporter,
					onCancel: viewModel.didRequestCancelAddingRepository
				)
			}
		}
		.onGeometryChange(for: Bool.self) { geometry in
			geometry.size.width < 880
		} action: { narrow in
			if narrow, columnVisibility != .detailOnly {
				restoreSidebar = true
				columnVisibility = .detailOnly
			} else if !narrow, restoreSidebar {
				columnVisibility = .all
				restoreSidebar = false
			}
		}
		.navigationTitle(title)
		.task {
			restoreRepositoryWindows()
		}
		.toolbar {
			ToolbarItem(placement: .navigation) {
				repositoryTitle(
					title,
					status: activityDescription ?? workspaceToolbar?.idleStatusDescription,
					isWorking: activityDescription != nil
				)
				.id(title)
				.padding(.leading, 8)
			}
			.sharedBackgroundVisibility(.hidden)

			if let workspaceToolbar {
				if let branchName = workspaceToolbar.branchName {
					ToolbarItem(placement: .principal) {
						Text(branchName)
							.font(.headline)
							.lineLimit(1)
							.truncationMode(.middle)
							.frame(maxWidth: 240)
					}
					.sharedBackgroundVisibility(.hidden)
				}

				workspaceToolbar
			}
		}
		.toolbarRole(.editor)
		.toolbar(removing: .title)
		.fileImporter(
			isPresented: folderImporterPresentation,
			allowedContentTypes: [.folder],
			allowsMultipleSelection:
				windowViewModel.folderImportRequest?.allowsMultipleSelection ?? false
		) { handleFolderImport($0) }
		.modifier(RepositoryErrorAlertModifier(message: repositoryAlertMessage))
	}

	private var repositoryAlertMessage: Binding<String?> {
		Binding(
			get: { savedRepositoryAlert ?? viewModel.alertMessage },
			set: { message in
				if savedRepositoryAlert != nil {
					savedRepositoryAlert = message
				} else {
					viewModel.alertMessage = message
				}
			})
	}

	private func repositoryTitle(_ title: String, status: String?, isWorking: Bool) -> some View {
		HStack(spacing: 6) {
			Group {
				if isWorking {
					ProgressView()
						.controlSize(.small)
				} else {
					Image(systemName: "folder")
						.foregroundStyle(.secondary)
				}
			}
			.frame(width: 18, height: 18)
			.accessibilityHidden(true)

			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.font(.headline)

				if let status {
					Text(status)
						.font(.subheadline)
						.foregroundStyle(.secondary)
				}
			}
			.lineLimit(1)
			.truncationMode(.middle)
			.frame(maxWidth: 240, alignment: .leading)
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(Text(title))
		.accessibilityValue(Text(status ?? ""))
		.help(status.map { title + "\n" + $0 } ?? title)
		.accessibilityAddTraits(.isHeader)
	}

	@ViewBuilder
	private var sidebar: some View {
		if let repositoryTab {
			let workspace = repositoryTab.workspace
			RepositorySidebar(
				navigation: workspace.viewModel.navigation,
				changesViewModel: workspace.changesViewModel,
				operationViewModel: workspace.operationViewModel,
				referencesViewModel: workspace.referencesViewModel,
				remotesViewModel: workspace.remotesViewModel,
				stashesViewModel: workspace.stashesViewModel
			)
		} else {
			List(selection: $browserSource) {
				Label("Local", systemImage: "folder")
					.tag(RepositoryWelcomeSource.local)
				Label("Remote", systemImage: "network")
					.tag(RepositoryWelcomeSource.remote)
			}
			.listStyle(.sidebar)
		}
	}

	private func presentNewBranch() {
		repositoryTab?.workspace.referencesViewModel.didPresentNewBranch()
	}

	private func presentRepositoryImporter() {
		windowViewModel.didPresentRepositoryImporter()
	}

	private func handleFolderImport(_ result: Result<[URL], any Error>) {
		guard let request = windowViewModel.consumeFolderImportRequest() else { return }

		switch result {
		case .success(let urls):
			switch request {
			case .openRepository:
				viewModel.didChooseRepositories(
					urls,
					actions: .init(didOpenRepository: showRepository)
				)
			case .clone(let remoteURL):
				guard let url = urls.first else { return }
				viewModel.didRequestCloneRepository(
					from: remoteURL,
					into: url,
					actions: .init(didOpenRepository: showRepository)
				)
			}
		case .failure(let error):
			guard isUserCancellation(error) == false else { return }
			viewModel.alertMessage = error.localizedDescription
		}
	}

	private func isUserCancellation(_ error: any Error) -> Bool {
		let error = error as NSError
		return error.domain == NSCocoaErrorDomain && error.code == NSUserCancelledError
	}

	private var repositoryTab: RepositoryTab? {
		viewModel.tab(id: repositoryID)
	}

	private var repositoryWorkspaceToolbar: RepositoryWorkspaceToolbar? {
		guard let workspace = (repositoryTab ?? viewModel.selectedTab)?.workspace else { return nil }
		return RepositoryWorkspaceToolbar(
			viewModel: workspace.viewModel,
			operationViewModel: workspace.operationViewModel,
			referencesViewModel: workspace.referencesViewModel,
			syncViewModel: workspace.syncViewModel,
			remotesViewModel: workspace.remotesViewModel,
			allowsRepositoryActions: repositoryTab != nil,
			onCreateBranch: presentNewBranch
		)
	}

	private var folderImporterPresentation: Binding<Bool> {
		Binding(
			get: { windowViewModel.isFolderImporterPresented },
			set: { isPresented in
				if !isPresented {
					windowViewModel.didDismissFolderImporter()
				}
			}
		)
	}

	private func restoreRepositoryWindows() {
		guard
			let coordinator,
			let restoration = viewModel.requestWindowRestoration(currentRepositoryID: repositoryID)
		else { return }

		repositoryID = restoration.primaryRepositoryID
		if repositoryID == nil, !viewModel.tabs.isEmpty { browserSource = .local }
		coordinator.restoreRepositoryWindows(restoration)
	}

	private func openSavedRepository(_ id: RepositoryTab.ID) {
		do {
			try viewModel.openSavedRepository(id, actions: .init(didOpenRepository: showRepository))
		} catch {
			savedRepositoryAlert = error.localizedDescription
		}
	}

	private func removeSavedRepository(_ id: RepositoryTab.ID) {
		viewModel.didRequestRemoveRepository(id)
		if viewModel.tab(id: id) == nil { coordinator?.closeRepositoryWindows(id) }
	}

	private func showRepository(_ id: RepositoryTab.ID) {
		guard coordinator?.focusRepositoryIfOpen(id) != true else { return }
		if repositoryID == nil {
			repositoryID = id
		} else if repositoryID != id {
			coordinator?.openNewTab(repositoryID: id, from: nil)
		}
	}

}
