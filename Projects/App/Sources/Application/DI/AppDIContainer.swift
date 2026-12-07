import CoreGitCredential
import CoreGitExecutionInterface
import CoreRepositoryDiffInterface
import CoreRuntimeConfiguration
import CoreRuntimeConfigurationInterface
import DataCommitIntelligence
import DataGitHub
import DataGitProcess
import DataGitProcessInterface
import DataRepositoryChanges
import DataRepositoryCommit
import DataRepositoryCommitPlanning
import DataRepositoryConflicts
import DataRepositoryContent
import DataRepositoryDiff
import DataRepositoryHistory
import DataRepositoryOpening
import DataRepositoryOperations
import DataRepositoryPersistence
import DataRepositoryReferences
import DataRepositoryRemotes
import DataRepositoryStashes
import DataRepositorySync
import DataRepositoryTree
import DomainRepositoryChanges
import DomainRepositoryCommit
import DomainRepositoryCommitPlanning
import DomainRepositoryConflicts
import DomainRepositoryContent
import DomainRepositoryDiff
import DomainRepositoryOperations
import DomainRepositoryReferences
import DomainRepositoryRemotes
import DomainRepositoryStashes
import DomainRepositorySync
import DomainRepositoryTabs
import DomainRepositoryTree
import FeatureGitAccount
import FeatureGitAccountInterface
import Foundation
import SwiftUI

@MainActor
final class AppDIContainer {
	static let shared = AppDIContainer()
	let accountViewModel: GitAccountViewModel
	let windowTabCoordinator: any RepositoryWindowTabCoordinating
	private let noticeCenter: RepositoryNoticeCenter
	private let viewModelResult: Result<RepositoryTabsViewModel, Error>

	private init() {
		let noticeCenter = RepositoryNoticeCenter()
		let configuration = PluminonRuntimeConfiguration.current
		let credentialStore = GitCredentialStore(
			service: configuration.credentialNamespace + ".GitCredential.Isolated")
		let saveDecisions = GitCredentialSaveDecisionStore(
			suiteName: configuration.credentialNamespace + ".GitCredential")
		let accountViewModel = Self.makeGitAccountViewModel(store: credentialStore)
		let isRunningTests =
			ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
		if !isRunningTests { accountViewModel.load() }
		self.noticeCenter = noticeCenter
		self.accountViewModel = accountViewModel
		let runner = GitProcessRunner(
			configuration: GitProcessConfiguration(
				executableURL: Bundle.main.bundleURL.appending(path: "Contents/Resources/Git/bin/git"),
				runtimeURL: Bundle.main.bundleURL.appending(path: "Contents/Resources/Git"),
				askPassHelperURL: PluminonAskPassLocator.bundledHelperURL,
				globalConfigurationURL: PluminonRuntimeConfiguration.gitIdentityURL,
				noticeHandler: { notice in noticeCenter.post(notice) }
			),
			credentialStore: credentialStore,
			credentialHelper: GitCredentialHelper(store: credentialStore, decisionStore: saveDecisions),
			decisionStore: saveDecisions
		)
		let result: Result<RepositoryTabsViewModel, Error> = Result {
			try Self.makeTabsViewModel(
				runner: runner, configuration: configuration, isRunningTests: isRunningTests)
		}
		viewModelResult = result
		windowTabCoordinator = NativeWindowTabCoordinator(
			actions: .init(
				didSelectRepository: { id in
					if case .success(let viewModel) = result {
						viewModel.didSelectTab(id)
					}
				},
				didCloseRepository: { id in
					if case .success(let viewModel) = result {
						viewModel.didCloseRepositoryWindow(id)
					}
				},
				didCloseLastWindow: {
					if case .success(let viewModel) = result {
						viewModel.didCloseLastRepositoryWindow()
					}
				}
			),
			makeRootView: { repositoryID in
				AnyView(
					AppDIContainer.makeRepositoryRootView(
						viewModelResult: result,
						noticeCenter: noticeCenter,
						accountViewModel: accountViewModel,
						repositoryID: repositoryID
					)
					.environment(\.diffPresentationViews, AppDiffPresentationViews.views)
				)
			}
		)
	}

	static func makeGitAccountViewModel(store: GitCredentialStore? = nil) -> GitAccountViewModel {
		GitAccountViewModel(
			store: store
				?? GitCredentialStore(
					service: PluminonRuntimeConfiguration.credentialNamespace + ".GitCredential.Isolated"),
			client: GitHubAuthenticationClient.makeClient(),
			settings: GitAccountSettings(identityURL: PluminonRuntimeConfiguration.gitIdentityURL)
		)
	}

	private static func makeTabsViewModel(
		runner: any GitCommandRunning, configuration: RuntimeConfiguration, isRunningTests: Bool
	) throws -> RepositoryTabsViewModel {
		let opening = LocalGitOpeningRepository.makeRepository(runner: runner)
		let history = LocalGitHistoryRepository.makeRepository(runner: runner)
		let tree = LocalGitTreeRepository.makeRepository(runner: runner)
		let sync = LocalGitSyncRepository(runner: runner)
		let content = DefaultRepositoryContentUseCase(
			repository: LocalGitContentRepository.makeRepository(runner: runner),
			readHistory: history.requestCommitHistory,
			readTree: tree.requestFileTree
		)
		let workspaceAssembly = RepositoryWorkspaceAssembly(
			dependencies: .init(
				contentUseCase: content,
				changesUseCase: DefaultRepositoryChangesUseCase(
					repository: LocalGitChangesRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				diffUseCase: DefaultRepositoryDiffUseCase(
					repository: LocalGitDiffRepository.makeRepository(runner: runner)),
				commitUseCase: DefaultRepositoryCommitUseCase(
					repository: LocalGitCommitRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				referencesUseCase: DefaultRepositoryReferencesUseCase(
					repository: LocalGitReferencesRepository.makeRepository(
						runner: runner, fetchRemote: sync.requestFetch(remote:at:allowsUserInteraction:)),
					loadSnapshot: content.loadSnapshot),
				remotesUseCase: DefaultRepositoryRemotesUseCase(
					repository: LocalGitRemotesRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				syncUseCase: DefaultRepositorySyncUseCase(
					repository: sync, loadSnapshot: content.loadSnapshot),
				stashesUseCase: DefaultRepositoryStashesUseCase(
					repository: LocalGitStashesRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				operationsUseCase: DefaultRepositoryOperationsUseCase(
					repository: LocalGitOperationsRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				conflictsUseCase: DefaultRepositoryConflictsUseCase(
					repository: LocalGitConflictsRepository.makeRepository(runner: runner),
					loadSnapshot: content.loadSnapshot),
				treeUseCase: DefaultRepositoryTreeUseCase(repository: tree),
				externalEditorOpener: WorkspaceExternalEditorOpener(),
				commitPlanningUseCase: DefaultRepositoryCommitPlanningUseCase(
					repository: LocalGitCommitPlanningRepository.makeRepository(runner: runner),
					generator: FoundationModelCommitPlanGenerator.makeGenerator())
			)
		)
		return RepositoryTabsViewModel(
			dependencies: .init(
				useCase: DefaultRepositoryTabsUseCase(
					store: try SwiftDataSavedRepositoryStore(
						storage: isRunningTests ? .inMemory : .directory(configuration.applicationSupportURL)),
					openRepositoryRoot: opening.requestRepositoryRoot,
					cloneIntoDirectory: opening.requestCloneRepository
				),
				makeWorkspace: { repositoryURL in
					workspaceAssembly.makeWorkspace(repositoryURL: repositoryURL)
				}
			)
		)
	}

	func makeRepositoryRootView(repositoryID: Binding<UUID?>) -> AnyView {
		AnyView(
			Self.makeRepositoryRootView(
				viewModelResult: viewModelResult,
				noticeCenter: noticeCenter,
				accountViewModel: accountViewModel,
				repositoryID: repositoryID
			)
			.environment(\.windowTabCoordinator, windowTabCoordinator)
			.environment(\.diffPresentationViews, AppDiffPresentationViews.views)
		)
	}

	private static func makeRepositoryRootView(
		viewModelResult: Result<RepositoryTabsViewModel, Error>,
		noticeCenter: RepositoryNoticeCenter,
		accountViewModel: GitAccountViewModel,
		repositoryID: Binding<UUID?>
	) -> AnyView {
		switch viewModelResult {
		case .success(let viewModel):
			return AnyView(
				RepositoryRootView(
					viewModel: viewModel,
					noticeCenter: noticeCenter,
					accountViewModel: accountViewModel,
					repositoryID: repositoryID
				)
			)
		case .failure(let error):
			return AnyView(
				ContentUnavailableView(
					"Unable to Open Pluminon",
					systemImage: "externaldrive.badge.exclamationmark",
					description: Text(error.localizedDescription)
				)
			)
		}
	}
}
