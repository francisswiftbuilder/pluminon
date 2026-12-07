// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositorySync: Target {
		.data(
			implements: .repositorySync,
			factory: .init(
				destinations: .dataRepositorySyncDestinations,
				bundlePrefix: .dataRepositorySyncBundlePrefix,
				deploymentTargets: .dataRepositorySyncDeploymentTargets,
				infoPlist: .dataRepositorySyncInfoPlist,
				scripts: .dataRepositorySyncTargetScripts,
				dependencies: .dataRepositorySyncDependencies,
				settings: .dataRepositorySyncSettings,
				coreDataModels: .dataRepositorySyncCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositorySync: TargetReference {
		.data(implements: .repositorySync)
	}
}

extension Target {
	public static var dataRepositorySyncInterface: Target {
		.data(
			interface: .repositorySync,
			factory: .init(
				destinations: .dataRepositorySyncInterfaceDestinations,
				bundlePrefix: .dataRepositorySyncInterfaceBundlePrefix,
				deploymentTargets: .dataRepositorySyncInterfaceDeploymentTargets,
				infoPlist: .dataRepositorySyncInterfaceInfoPlist,
				scripts: .dataRepositorySyncInterfaceTargetScripts,
				dependencies: .dataRepositorySyncInterfaceDependencies,
				settings: .dataRepositorySyncInterfaceSettings,
				coreDataModels: .dataRepositorySyncInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositorySyncInterface: TargetReference {
		.data(interface: .repositorySync)
	}
}
