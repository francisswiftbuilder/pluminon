// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryContent: Target {
		.data(
			implements: .repositoryContent,
			factory: .init(
				destinations: .dataRepositoryContentDestinations,
				bundlePrefix: .dataRepositoryContentBundlePrefix,
				deploymentTargets: .dataRepositoryContentDeploymentTargets,
				infoPlist: .dataRepositoryContentInfoPlist,
				scripts: .dataRepositoryContentTargetScripts,
				dependencies: .dataRepositoryContentDependencies,
				settings: .dataRepositoryContentSettings,
				coreDataModels: .dataRepositoryContentCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryContent: TargetReference {
		.data(implements: .repositoryContent)
	}
}

extension Target {
	public static var dataRepositoryContentInterface: Target {
		.data(
			interface: .repositoryContent,
			factory: .init(
				destinations: .dataRepositoryContentInterfaceDestinations,
				bundlePrefix: .dataRepositoryContentInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryContentInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryContentInterfaceInfoPlist,
				scripts: .dataRepositoryContentInterfaceTargetScripts,
				dependencies: .dataRepositoryContentInterfaceDependencies,
				settings: .dataRepositoryContentInterfaceSettings,
				coreDataModels: .dataRepositoryContentInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryContentInterface: TargetReference {
		.data(interface: .repositoryContent)
	}
}
