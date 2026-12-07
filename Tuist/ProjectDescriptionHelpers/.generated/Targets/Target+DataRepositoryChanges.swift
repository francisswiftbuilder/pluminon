// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryChanges: Target {
		.data(
			implements: .repositoryChanges,
			factory: .init(
				destinations: .dataRepositoryChangesDestinations,
				bundlePrefix: .dataRepositoryChangesBundlePrefix,
				deploymentTargets: .dataRepositoryChangesDeploymentTargets,
				infoPlist: .dataRepositoryChangesInfoPlist,
				scripts: .dataRepositoryChangesTargetScripts,
				dependencies: .dataRepositoryChangesDependencies,
				settings: .dataRepositoryChangesSettings,
				coreDataModels: .dataRepositoryChangesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryChanges: TargetReference {
		.data(implements: .repositoryChanges)
	}
}

extension Target {
	public static var dataRepositoryChangesInterface: Target {
		.data(
			interface: .repositoryChanges,
			factory: .init(
				destinations: .dataRepositoryChangesInterfaceDestinations,
				bundlePrefix: .dataRepositoryChangesInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryChangesInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryChangesInterfaceInfoPlist,
				scripts: .dataRepositoryChangesInterfaceTargetScripts,
				dependencies: .dataRepositoryChangesInterfaceDependencies,
				settings: .dataRepositoryChangesInterfaceSettings,
				coreDataModels: .dataRepositoryChangesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryChangesInterface: TargetReference {
		.data(interface: .repositoryChanges)
	}
}
