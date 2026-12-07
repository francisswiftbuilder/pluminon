// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryTree: Target {
		.domain(
			implements: .repositoryTree,
			factory: .init(
				destinations: .domainRepositoryTreeDestinations,
				bundlePrefix: .domainRepositoryTreeBundlePrefix,
				deploymentTargets: .domainRepositoryTreeDeploymentTargets,
				infoPlist: .domainRepositoryTreeInfoPlist,
				scripts: .domainRepositoryTreeTargetScripts,
				dependencies: .domainRepositoryTreeDependencies,
				settings: .domainRepositoryTreeSettings,
				coreDataModels: .domainRepositoryTreeCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryTree: TargetReference {
		.domain(implements: .repositoryTree)
	}
}

extension Target {
	public static var domainRepositoryTreeInterface: Target {
		.domain(
			interface: .repositoryTree,
			factory: .init(
				destinations: .domainRepositoryTreeInterfaceDestinations,
				bundlePrefix: .domainRepositoryTreeInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryTreeInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryTreeInterfaceInfoPlist,
				scripts: .domainRepositoryTreeInterfaceTargetScripts,
				dependencies: .domainRepositoryTreeInterfaceDependencies,
				settings: .domainRepositoryTreeInterfaceSettings,
				coreDataModels: .domainRepositoryTreeInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryTreeInterface: TargetReference {
		.domain(interface: .repositoryTree)
	}
}
