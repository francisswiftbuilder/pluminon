// AUTO-GENERATED. DO NOT EDIT.
import Foundation
import ProjectDescription
import TargetPlugin

public enum Module: String, ModuleAppType {
	case App
	public var name: String { rawValue }
}

extension ModuleAppType where Self == Module {
	public static var app: Module { .App }
}

public extension Module {
	enum Feature: String, CaseIterable, ModuleFeatureType {
		case GitAccount
		case GitHubBrowser
		case RepositoryChanges
		case RepositoryChangesDiff
		case RepositoryCommit
		case RepositoryCommitPlanning
		case RepositoryConflicts
		case RepositoryHistory
		case RepositoryOperations
		case RepositoryReferences
		case RepositoryRemotes
		case RepositorySidebar
		case RepositoryStashes
		case RepositorySync
		case RepositoryTree
		case RepositoryWelcome
		case Settings
		public var name: String { rawValue }
	}
}

extension ModuleFeatureType where Self == Module.Feature {
	public static var gitAccount: Module.Feature { .GitAccount }
	public static var gitHubBrowser: Module.Feature { .GitHubBrowser }
	public static var repositoryChanges: Module.Feature { .RepositoryChanges }
	public static var repositoryChangesDiff: Module.Feature { .RepositoryChangesDiff }
	public static var repositoryCommit: Module.Feature { .RepositoryCommit }
	public static var repositoryCommitPlanning: Module.Feature { .RepositoryCommitPlanning }
	public static var repositoryConflicts: Module.Feature { .RepositoryConflicts }
	public static var repositoryHistory: Module.Feature { .RepositoryHistory }
	public static var repositoryOperations: Module.Feature { .RepositoryOperations }
	public static var repositoryReferences: Module.Feature { .RepositoryReferences }
	public static var repositoryRemotes: Module.Feature { .RepositoryRemotes }
	public static var repositorySidebar: Module.Feature { .RepositorySidebar }
	public static var repositoryStashes: Module.Feature { .RepositoryStashes }
	public static var repositorySync: Module.Feature { .RepositorySync }
	public static var repositoryTree: Module.Feature { .RepositoryTree }
	public static var repositoryWelcome: Module.Feature { .RepositoryWelcome }
	public static var settings: Module.Feature { .Settings }
}

public extension Module {
	enum Domain: String, CaseIterable, ModuleDomainType {
		case GitHub
		case RepositoryChanges
		case RepositoryCommit
		case RepositoryCommitPlanning
		case RepositoryConflicts
		case RepositoryContent
		case RepositoryDiff
		case RepositoryHistory
		case RepositoryOpening
		case RepositoryOperations
		case RepositoryReferences
		case RepositoryRemotes
		case RepositoryStashes
		case RepositorySync
		case RepositoryTabs
		case RepositoryTree
		public var name: String { rawValue }
	}
}

extension ModuleDomainType where Self == Module.Domain {
	public static var gitHub: Module.Domain { .GitHub }
	public static var repositoryChanges: Module.Domain { .RepositoryChanges }
	public static var repositoryCommit: Module.Domain { .RepositoryCommit }
	public static var repositoryCommitPlanning: Module.Domain { .RepositoryCommitPlanning }
	public static var repositoryConflicts: Module.Domain { .RepositoryConflicts }
	public static var repositoryContent: Module.Domain { .RepositoryContent }
	public static var repositoryDiff: Module.Domain { .RepositoryDiff }
	public static var repositoryHistory: Module.Domain { .RepositoryHistory }
	public static var repositoryOpening: Module.Domain { .RepositoryOpening }
	public static var repositoryOperations: Module.Domain { .RepositoryOperations }
	public static var repositoryReferences: Module.Domain { .RepositoryReferences }
	public static var repositoryRemotes: Module.Domain { .RepositoryRemotes }
	public static var repositoryStashes: Module.Domain { .RepositoryStashes }
	public static var repositorySync: Module.Domain { .RepositorySync }
	public static var repositoryTabs: Module.Domain { .RepositoryTabs }
	public static var repositoryTree: Module.Domain { .RepositoryTree }
}

public extension Module {
	enum Data: String, CaseIterable, ModuleDataType {
		case CommitIntelligence
		case GitHub
		case GitProcess
		case RepositoryChanges
		case RepositoryCommit
		case RepositoryCommitPlanning
		case RepositoryConflicts
		case RepositoryContent
		case RepositoryDiff
		case RepositoryHistory
		case RepositoryOpening
		case RepositoryOperations
		case RepositoryPersistence
		case RepositoryReferences
		case RepositoryRemotes
		case RepositoryStashes
		case RepositorySync
		case RepositoryTree
		public var name: String { rawValue }
	}
}

extension ModuleDataType where Self == Module.Data {
	public static var commitIntelligence: Module.Data { .CommitIntelligence }
	public static var gitHub: Module.Data { .GitHub }
	public static var gitProcess: Module.Data { .GitProcess }
	public static var repositoryChanges: Module.Data { .RepositoryChanges }
	public static var repositoryCommit: Module.Data { .RepositoryCommit }
	public static var repositoryCommitPlanning: Module.Data { .RepositoryCommitPlanning }
	public static var repositoryConflicts: Module.Data { .RepositoryConflicts }
	public static var repositoryContent: Module.Data { .RepositoryContent }
	public static var repositoryDiff: Module.Data { .RepositoryDiff }
	public static var repositoryHistory: Module.Data { .RepositoryHistory }
	public static var repositoryOpening: Module.Data { .RepositoryOpening }
	public static var repositoryOperations: Module.Data { .RepositoryOperations }
	public static var repositoryPersistence: Module.Data { .RepositoryPersistence }
	public static var repositoryReferences: Module.Data { .RepositoryReferences }
	public static var repositoryRemotes: Module.Data { .RepositoryRemotes }
	public static var repositoryStashes: Module.Data { .RepositoryStashes }
	public static var repositorySync: Module.Data { .RepositorySync }
	public static var repositoryTree: Module.Data { .RepositoryTree }
}

public extension Module {
	enum Core: String, CaseIterable, ModuleCoreType {
		case FileMonitoring
		case GitCredential
		case GitExecution
		case RepositoryDiff
		case RepositorySearch
		case RepositoryUI
		case RuntimeConfiguration
		public var name: String { rawValue }
	}
}

extension ModuleCoreType where Self == Module.Core {
	public static var fileMonitoring: Module.Core { .FileMonitoring }
	public static var gitCredential: Module.Core { .GitCredential }
	public static var gitExecution: Module.Core { .GitExecution }
	public static var repositoryDiff: Module.Core { .RepositoryDiff }
	public static var repositorySearch: Module.Core { .RepositorySearch }
	public static var repositoryUI: Module.Core { .RepositoryUI }
	public static var runtimeConfiguration: Module.Core { .RuntimeConfiguration }
}

public extension Module {
	enum Shared: String, CaseIterable, ModuleSharedType {
		case GitDiff
		case GitError
		case GitHub
		case RepositoryState
		public var name: String { rawValue }
	}
}

extension ModuleSharedType where Self == Module.Shared {
	public static var gitDiff: Module.Shared { .GitDiff }
	public static var gitError: Module.Shared { .GitError }
	public static var gitHub: Module.Shared { .GitHub }
	public static var repositoryState: Module.Shared { .RepositoryState }
}
