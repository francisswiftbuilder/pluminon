// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryTree: Target {
		.feature(
			implements: .repositoryTree,
			factory: .init(
				destinations: .featureRepositoryTreeDestinations,
				bundlePrefix: .featureRepositoryTreeBundlePrefix,
				deploymentTargets: .featureRepositoryTreeDeploymentTargets,
				infoPlist: .featureRepositoryTreeInfoPlist,
				scripts: .featureRepositoryTreeTargetScripts,
				dependencies: .featureRepositoryTreeDependencies,
				settings: .featureRepositoryTreeSettings,
				coreDataModels: .featureRepositoryTreeCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryTree: TargetReference {
		.feature(implements: .repositoryTree)
	}
}

extension Target {
	public static var featureRepositoryTreeInterface: Target {
		.feature(
			interface: .repositoryTree,
			factory: .init(
				destinations: .featureRepositoryTreeInterfaceDestinations,
				bundlePrefix: .featureRepositoryTreeInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryTreeInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryTreeInterfaceInfoPlist,
				scripts: .featureRepositoryTreeInterfaceTargetScripts,
				dependencies: .featureRepositoryTreeInterfaceDependencies,
				settings: .featureRepositoryTreeInterfaceSettings,
				coreDataModels: .featureRepositoryTreeInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryTreeInterface: TargetReference {
		.feature(interface: .repositoryTree)
	}
}

extension Target {
	public static var featureRepositoryTreeTests: Target {
		.feature(
			tests: .repositoryTree,
			factory: .init(
				destinations: .featureRepositoryTreeTestsDestinations,
				bundlePrefix: .featureRepositoryTreeTestsBundlePrefix,
				deploymentTargets: .featureRepositoryTreeTestsDeploymentTargets,
				infoPlist: .featureRepositoryTreeTestsInfoPlist,
				scripts: .featureRepositoryTreeTestsTargetScripts,
				dependencies: .featureRepositoryTreeTestsDependencies,
				settings: .featureRepositoryTreeTestsSettings,
				coreDataModels: .featureRepositoryTreeTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryTreeTests: TargetReference {
		.feature(tests: .repositoryTree)
	}
}
