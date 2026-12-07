// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryHistory: Target {
		.data(
			implements: .repositoryHistory,
			factory: .init(
				destinations: .dataRepositoryHistoryDestinations,
				bundlePrefix: .dataRepositoryHistoryBundlePrefix,
				deploymentTargets: .dataRepositoryHistoryDeploymentTargets,
				infoPlist: .dataRepositoryHistoryInfoPlist,
				scripts: .dataRepositoryHistoryTargetScripts,
				dependencies: .dataRepositoryHistoryDependencies,
				settings: .dataRepositoryHistorySettings,
				coreDataModels: .dataRepositoryHistoryCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryHistory: TargetReference {
		.data(implements: .repositoryHistory)
	}
}

extension Target {
	public static var dataRepositoryHistoryInterface: Target {
		.data(
			interface: .repositoryHistory,
			factory: .init(
				destinations: .dataRepositoryHistoryInterfaceDestinations,
				bundlePrefix: .dataRepositoryHistoryInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryHistoryInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryHistoryInterfaceInfoPlist,
				scripts: .dataRepositoryHistoryInterfaceTargetScripts,
				dependencies: .dataRepositoryHistoryInterfaceDependencies,
				settings: .dataRepositoryHistoryInterfaceSettings,
				coreDataModels: .dataRepositoryHistoryInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryHistoryInterface: TargetReference {
		.data(interface: .repositoryHistory)
	}
}
