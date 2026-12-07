// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryTree: Target {
		.data(
			implements: .repositoryTree,
			factory: .init(
				destinations: .dataRepositoryTreeDestinations,
				bundlePrefix: .dataRepositoryTreeBundlePrefix,
				deploymentTargets: .dataRepositoryTreeDeploymentTargets,
				infoPlist: .dataRepositoryTreeInfoPlist,
				scripts: .dataRepositoryTreeTargetScripts,
				dependencies: .dataRepositoryTreeDependencies,
				settings: .dataRepositoryTreeSettings,
				coreDataModels: .dataRepositoryTreeCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryTree: TargetReference {
		.data(implements: .repositoryTree)
	}
}

extension Target {
	public static var dataRepositoryTreeInterface: Target {
		.data(
			interface: .repositoryTree,
			factory: .init(
				destinations: .dataRepositoryTreeInterfaceDestinations,
				bundlePrefix: .dataRepositoryTreeInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryTreeInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryTreeInterfaceInfoPlist,
				scripts: .dataRepositoryTreeInterfaceTargetScripts,
				dependencies: .dataRepositoryTreeInterfaceDependencies,
				settings: .dataRepositoryTreeInterfaceSettings,
				coreDataModels: .dataRepositoryTreeInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryTreeInterface: TargetReference {
		.data(interface: .repositoryTree)
	}
}
