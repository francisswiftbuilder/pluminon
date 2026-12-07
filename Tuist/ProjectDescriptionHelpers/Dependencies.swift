import ProjectDescription

extension Array: TargetDependencies where Element == TargetDependency {
	public static var appDependencies: [TargetDependency] {
		[
			.core(implements: .fileMonitoring),
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
			.core(interface: .gitExecution),
			.core(implements: .repositoryDiff),
			.core(interface: .repositoryDiff),
			.core(implements: .repositorySearch),
			.core(interface: .repositorySearch),
			.core(implements: .repositoryUI),
			.core(implements: .runtimeConfiguration),
			.core(interface: .runtimeConfiguration),
			.data(implements: .commitIntelligence),
			.data(implements: .gitHub),
			.data(implements: .gitProcess),
			.data(interface: .gitProcess),
			.data(implements: .repositoryChanges),
			.data(implements: .repositoryCommit),
			.data(implements: .repositoryCommitPlanning),
			.data(implements: .repositoryConflicts),
			.data(implements: .repositoryContent),
			.data(implements: .repositoryDiff),
			.data(implements: .repositoryHistory),
			.data(implements: .repositoryOpening),
			.data(implements: .repositoryOperations),
			.data(implements: .repositoryPersistence),
			.data(implements: .repositoryReferences),
			.data(implements: .repositoryRemotes),
			.data(implements: .repositoryStashes),
			.data(implements: .repositorySync),
			.data(implements: .repositoryTree),
			.domain(implements: .repositoryChanges),
			.domain(interface: .repositoryChanges),
			.domain(implements: .repositoryCommit),
			.domain(interface: .repositoryCommit),
			.domain(implements: .repositoryCommitPlanning),
			.domain(interface: .repositoryCommitPlanning),
			.domain(implements: .repositoryConflicts),
			.domain(interface: .repositoryConflicts),
			.domain(implements: .repositoryContent),
			.domain(interface: .repositoryContent),
			.domain(implements: .repositoryDiff),
			.domain(interface: .repositoryDiff),
			.domain(implements: .repositoryOperations),
			.domain(interface: .repositoryOperations),
			.domain(implements: .repositoryReferences),
			.domain(interface: .repositoryReferences),
			.domain(implements: .repositoryRemotes),
			.domain(interface: .repositoryRemotes),
			.domain(implements: .repositoryStashes),
			.domain(interface: .repositoryStashes),
			.domain(implements: .repositorySync),
			.domain(interface: .repositorySync),
			.domain(implements: .repositoryTabs),
			.domain(interface: .repositoryTabs),
			.domain(implements: .repositoryTree),
			.domain(interface: .repositoryTree),
			.feature(implements: .gitAccount),
			.feature(interface: .gitAccount),
			.feature(implements: .gitHubBrowser),
			.feature(interface: .gitHubBrowser),
			.feature(implements: .repositoryChanges),
			.feature(implements: .repositoryChangesDiff),
			.feature(implements: .repositoryCommit),
			.feature(interface: .repositoryCommit),
			.feature(implements: .repositoryCommitPlanning),
			.feature(implements: .repositoryConflicts),
			.feature(implements: .repositoryHistory),
			.feature(implements: .repositoryOperations),
			.feature(implements: .repositoryReferences),
			.feature(implements: .repositoryRemotes),
			.feature(implements: .repositorySidebar),
			.feature(interface: .repositorySidebar),
			.feature(implements: .repositoryStashes),
			.feature(implements: .repositorySync),
			.feature(implements: .repositoryTree),
			.feature(implements: .repositoryWelcome),
			.feature(interface: .repositoryWelcome),
			.feature(implements: .settings),
			.feature(interface: .settings),
			.target(name: PluminonProduct.askPassTargetName),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .gitHub),
			.shared(interface: .repositoryState),
		]
	}

	public static var appTestsDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
			.core(implements: .gitExecution),
			.core(implements: .repositoryDiff),
			.core(interface: .repositoryDiff),
			.core(implements: .repositorySearch),
			.core(implements: .repositoryUI),
			.core(implements: .runtimeConfiguration),
			.data(implements: .commitIntelligence),
			.data(implements: .gitHub),
			.data(implements: .gitProcess),
			.data(interface: .gitProcess),
			.data(implements: .repositoryChanges),
			.data(implements: .repositoryCommit),
			.data(implements: .repositoryCommitPlanning),
			.data(implements: .repositoryConflicts),
			.data(implements: .repositoryContent),
			.data(implements: .repositoryDiff),
			.data(implements: .repositoryHistory),
			.data(implements: .repositoryOpening),
			.data(implements: .repositoryOperations),
			.data(implements: .repositoryReferences),
			.data(implements: .repositoryRemotes),
			.data(implements: .repositoryStashes),
			.data(implements: .repositorySync),
			.data(implements: .repositoryTree),
			.domain(interface: .gitHub),
			.domain(implements: .repositoryChanges),
			.domain(interface: .repositoryChanges),
			.domain(implements: .repositoryCommit),
			.domain(interface: .repositoryCommit),
			.domain(implements: .repositoryCommitPlanning),
			.domain(interface: .repositoryCommitPlanning),
			.domain(implements: .repositoryConflicts),
			.domain(interface: .repositoryConflicts),
			.domain(implements: .repositoryContent),
			.domain(interface: .repositoryContent),
			.domain(implements: .repositoryDiff),
			.domain(interface: .repositoryDiff),
			.domain(interface: .repositoryHistory),
			.domain(interface: .repositoryOpening),
			.domain(implements: .repositoryOperations),
			.domain(interface: .repositoryOperations),
			.domain(implements: .repositoryReferences),
			.domain(interface: .repositoryReferences),
			.domain(implements: .repositoryRemotes),
			.domain(interface: .repositoryRemotes),
			.domain(implements: .repositoryStashes),
			.domain(interface: .repositoryStashes),
			.domain(implements: .repositorySync),
			.domain(interface: .repositorySync),
			.domain(implements: .repositoryTabs),
			.domain(interface: .repositoryTabs),
			.domain(implements: .repositoryTree),
			.domain(interface: .repositoryTree),
			.feature(implements: .gitAccount),
			.feature(implements: .repositoryChanges),
			.feature(implements: .repositoryChangesDiff),
			.feature(implements: .repositoryCommit),
			.feature(implements: .repositoryCommitPlanning),
			.feature(implements: .repositoryConflicts),
			.feature(implements: .repositoryHistory),
			.feature(implements: .repositoryOperations),
			.feature(implements: .repositoryReferences),
			.feature(implements: .repositoryRemotes),
			.feature(interface: .repositorySidebar),
			.feature(implements: .repositoryStashes),
			.feature(implements: .repositorySync),
			.feature(implements: .repositoryTree),
			.feature(implements: .settings),
			.feature(interface: .settings),
			.target(name: environment.name),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var askPassDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
		]
	}

	public static var coreFileMonitoringDependencies: [TargetDependency] {
		[
			.core(interface: .fileMonitoring)
		]
	}

	public static var coreFileMonitoringTestsDependencies: [TargetDependency] {
		[
			.core(implements: .fileMonitoring)
		]
	}

	public static var coreGitCredentialDependencies: [TargetDependency] {
		[
			.core(interface: .gitCredential),
			.shared(interface: .gitHub),
		]
	}

	public static var coreGitCredentialTestsDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
		]
	}

	public static var coreGitExecutionDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryCommitPlanning),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var coreGitExecutionTestsDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution)
		]
	}

	public static var coreRepositoryDiffDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var coreRepositoryDiffInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitDiff)
		]
	}

	public static var coreRepositoryDiffTestsDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.shared(interface: .gitDiff),
		]
	}

	public static var coreRepositorySearchDependencies: [TargetDependency] {
		[
			.core(interface: .repositorySearch),
			.shared(interface: .gitDiff),
		]
	}

	public static var coreRepositorySearchTestsDependencies: [TargetDependency] {
		[
			.core(implements: .repositorySearch),
			.shared(interface: .gitDiff),
		]
	}

	public static var coreRepositoryUIDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryUI)
		]
	}

	public static var coreRuntimeConfigurationDependencies: [TargetDependency] {
		[
			.core(interface: .runtimeConfiguration)
		]
	}

	public static var dataCommitIntelligenceDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.data(interface: .commitIntelligence),
			.domain(interface: .repositoryCommitPlanning),
		]
	}

	public static var dataCommitIntelligenceInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryCommitPlanning)
		]
	}

	public static var dataCommitIntelligenceTestsDependencies: [TargetDependency] {
		[
			.data(implements: .commitIntelligence),
			.domain(interface: .repositoryCommitPlanning),
			.shared(interface: .gitError),
		]
	}

	public static var dataGitHubDependencies: [TargetDependency] {
		[
			.data(interface: .gitHub),
			.domain(interface: .gitHub),
			.shared(interface: .gitHub),
		]
	}

	public static var dataGitHubInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .gitHub)
		]
	}

	public static var dataGitHubTestsDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.data(implements: .gitHub),
			.domain(interface: .gitHub),
			.shared(interface: .gitHub),
		]
	}

	public static var dataGitProcessDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .gitProcess),
			.shared(interface: .gitError),
		]
	}

	public static var dataGitProcessInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitError)
		]
	}

	public static var dataRepositoryChangesDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryChanges),
			.domain(interface: .repositoryChanges),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryChangesInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryChanges),
		]
	}

	public static var dataRepositoryCommitDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryCommit),
			.domain(interface: .repositoryCommit),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryCommitInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryCommit),
		]
	}

	public static var dataRepositoryCommitPlanningDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryCommitPlanning),
			.domain(interface: .repositoryCommitPlanning),
			.shared(interface: .gitError),
		]
	}

	public static var dataRepositoryCommitPlanningInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryCommitPlanning),
		]
	}

	public static var dataRepositoryConflictsDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryConflicts),
			.domain(interface: .repositoryConflicts),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryConflictsInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryConflicts),
		]
	}

	public static var dataRepositoryContentDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryContent),
			.domain(interface: .repositoryContent),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryContentInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryContent),
		]
	}

	public static var dataRepositoryDiffDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryDiff),
			.domain(interface: .repositoryDiff),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryDiffInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryDiff),
		]
	}

	public static var dataRepositoryHistoryDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryHistory),
			.domain(interface: .repositoryHistory),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryHistoryInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryHistory),
		]
	}

	public static var dataRepositoryOpeningDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryOpening),
			.domain(interface: .repositoryOpening),
			.shared(interface: .gitError),
		]
	}

	public static var dataRepositoryOpeningInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryOpening),
		]
	}

	public static var dataRepositoryOperationsDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryOperations),
			.domain(interface: .repositoryOperations),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryOperationsInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryOperations),
		]
	}

	public static var dataRepositoryPersistenceDependencies: [TargetDependency] {
		[
			.data(interface: .repositoryPersistence),
			.domain(interface: .repositoryTabs),
		]
	}

	public static var dataRepositoryPersistenceTestsDependencies: [TargetDependency] {
		[
			.data(implements: .repositoryPersistence)
		]
	}

	public static var dataRepositoryReferencesDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryReferences),
			.domain(interface: .repositoryReferences),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryReferencesInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryReferences),
		]
	}

	public static var dataRepositoryRemotesDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryRemotes),
			.domain(interface: .repositoryRemotes),
			.shared(interface: .gitError),
		]
	}

	public static var dataRepositoryRemotesInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryRemotes),
		]
	}

	public static var dataRepositoryStashesDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryStashes),
			.domain(interface: .repositoryStashes),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryStashesInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryStashes),
		]
	}

	public static var dataRepositorySyncDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositorySync),
			.domain(interface: .repositorySync),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositorySyncInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositorySync),
		]
	}

	public static var dataRepositoryTreeDependencies: [TargetDependency] {
		[
			.core(implements: .gitExecution),
			.core(interface: .gitExecution),
			.data(interface: .repositoryTree),
			.domain(interface: .repositoryTree),
			.shared(interface: .repositoryState),
		]
	}

	public static var dataRepositoryTreeInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitExecution),
			.domain(interface: .repositoryTree),
		]
	}

	public static var domainGitHubInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitHub)
		]
	}

	public static var domainRepositoryChangesDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryChanges),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryChangesInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryCommitDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryCommit),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryCommitInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryCommitPlanningDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryCommitPlanning)
		]
	}

	public static var domainRepositoryCommitPlanningInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitDiff)
		]
	}

	public static var domainRepositoryConflictsDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryConflicts),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryConflictsInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryContentDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryContentInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryDiffDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryDiff),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryDiffInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryHistoryInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryOperationsDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryOperations),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryOperationsInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryReferencesDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryReferences),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryReferencesInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryRemotesDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryRemotes),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryRemotesInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryStashesDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryStashes),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositoryStashesInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositorySyncDependencies: [TargetDependency] {
		[
			.domain(interface: .repositorySync),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var domainRepositorySyncInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var domainRepositoryTabsDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryTabs)
		]
	}

	public static var domainRepositoryTreeDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryTree)
		]
	}

	public static var domainRepositoryTreeInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var featureGitAccountDependencies: [TargetDependency] {
		[
			.core(implements: .gitCredential),
			.core(interface: .gitCredential),
			.domain(interface: .gitHub),
			.feature(interface: .gitAccount),
			.shared(interface: .gitHub),
		]
	}

	public static var featureGitHubBrowserDependencies: [TargetDependency] {
		[
			.core(interface: .gitCredential),
			.feature(interface: .gitHubBrowser),
			.shared(interface: .gitHub),
		]
	}

	public static var featureGitHubBrowserInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .gitCredential),
			.shared(interface: .gitHub),
		]
	}

	public static var featureRepositoryChangesDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryChanges),
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryDiff),
			.feature(interface: .repositoryChanges),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryChangesDiffDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryDiff),
			.feature(interface: .repositoryChangesDiff),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryChangesDiffInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryDiff),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryChangesInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryChanges),
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryCommitDependencies: [TargetDependency] {
		[
			.feature(interface: .repositoryCommit),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryCommitInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryCommit),
			.domain(interface: .repositoryContent),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryCommitPlanningDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryCommitPlanning),
			.feature(interface: .repositoryCommitPlanning),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryCommitPlanningInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryCommitPlanning),
			.domain(interface: .repositoryContent),
		]
	}

	public static var featureRepositoryConflictsDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.core(implements: .repositorySearch),
			.core(interface: .repositorySearch),
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryConflicts),
			.feature(interface: .repositoryConflicts),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryConflictsInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryConflicts),
			.domain(interface: .repositoryContent),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryHistoryDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.core(interface: .repositoryDiff),
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryDiff),
			.feature(interface: .repositoryHistory),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryHistoryInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryDiff),
		]
	}

	public static var featureRepositoryHistoryTestsDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryChanges),
			.domain(interface: .repositoryDiff),
			.feature(implements: .repositoryHistory),
			.shared(interface: .gitDiff),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryOperationsDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryOperations),
			.feature(interface: .repositoryOperations),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryOperationsInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryOperations),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryReferencesDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryReferences),
			.feature(interface: .repositoryReferences),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryReferencesInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryReferences),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryRemotesDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryUI),
			.feature(interface: .repositoryRemotes),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryRemotesInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.domain(interface: .repositoryReferences),
			.domain(interface: .repositoryRemotes),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositorySidebarDependencies: [TargetDependency] {
		[
			.feature(interface: .repositorySidebar),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositorySidebarInterfaceDependencies: [TargetDependency] {
		[
			.shared(interface: .repositoryState)
		]
	}

	public static var featureRepositoryStashesDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryDiff),
			.core(interface: .repositoryDiff),
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryStashes),
			.feature(interface: .repositoryStashes),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryStashesInterfaceDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryStashes),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryStashesTestsDependencies: [TargetDependency] {
		[
			.core(interface: .repositoryDiff),
			.domain(interface: .repositoryStashes),
			.feature(implements: .repositoryStashes),
			.shared(interface: .gitDiff),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositorySyncDependencies: [TargetDependency] {
		[
			.domain(interface: .repositorySync),
			.feature(interface: .repositorySync),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositorySyncInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryContent),
			.domain(interface: .repositorySync),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryTreeDependencies: [TargetDependency] {
		[
			.core(implements: .repositoryUI),
			.domain(interface: .repositoryTree),
			.feature(interface: .repositoryTree),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryTreeInterfaceDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryTree)
		]
	}

	public static var featureRepositoryTreeTestsDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryTree),
			.feature(implements: .repositoryTree),
			.shared(interface: .gitError),
			.shared(interface: .repositoryState),
		]
	}

	public static var featureRepositoryWelcomeDependencies: [TargetDependency] {
		[
			.domain(interface: .repositoryTabs),
			.feature(interface: .repositoryWelcome),
		]
	}

	public static var featureSettingsDependencies: [TargetDependency] {
		[
			.feature(interface: .settings)
		]
	}

}
