// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryOpening: Target {
		.data(
			implements: .repositoryOpening,
			factory: .init(
				destinations: .dataRepositoryOpeningDestinations,
				bundlePrefix: .dataRepositoryOpeningBundlePrefix,
				deploymentTargets: .dataRepositoryOpeningDeploymentTargets,
				infoPlist: .dataRepositoryOpeningInfoPlist,
				scripts: .dataRepositoryOpeningTargetScripts,
				dependencies: .dataRepositoryOpeningDependencies,
				settings: .dataRepositoryOpeningSettings,
				coreDataModels: .dataRepositoryOpeningCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryOpening: TargetReference {
		.data(implements: .repositoryOpening)
	}
}

extension Target {
	public static var dataRepositoryOpeningInterface: Target {
		.data(
			interface: .repositoryOpening,
			factory: .init(
				destinations: .dataRepositoryOpeningInterfaceDestinations,
				bundlePrefix: .dataRepositoryOpeningInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryOpeningInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryOpeningInterfaceInfoPlist,
				scripts: .dataRepositoryOpeningInterfaceTargetScripts,
				dependencies: .dataRepositoryOpeningInterfaceDependencies,
				settings: .dataRepositoryOpeningInterfaceSettings,
				coreDataModels: .dataRepositoryOpeningInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryOpeningInterface: TargetReference {
		.data(interface: .repositoryOpening)
	}
}
