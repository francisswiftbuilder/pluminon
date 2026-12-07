// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryHistory: Target {
		.feature(
			implements: .repositoryHistory,
			factory: .init(
				destinations: .featureRepositoryHistoryDestinations,
				bundlePrefix: .featureRepositoryHistoryBundlePrefix,
				deploymentTargets: .featureRepositoryHistoryDeploymentTargets,
				infoPlist: .featureRepositoryHistoryInfoPlist,
				scripts: .featureRepositoryHistoryTargetScripts,
				dependencies: .featureRepositoryHistoryDependencies,
				settings: .featureRepositoryHistorySettings,
				coreDataModels: .featureRepositoryHistoryCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryHistory: TargetReference {
		.feature(implements: .repositoryHistory)
	}
}

extension Target {
	public static var featureRepositoryHistoryInterface: Target {
		.feature(
			interface: .repositoryHistory,
			factory: .init(
				destinations: .featureRepositoryHistoryInterfaceDestinations,
				bundlePrefix: .featureRepositoryHistoryInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryHistoryInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryHistoryInterfaceInfoPlist,
				scripts: .featureRepositoryHistoryInterfaceTargetScripts,
				dependencies: .featureRepositoryHistoryInterfaceDependencies,
				settings: .featureRepositoryHistoryInterfaceSettings,
				coreDataModels: .featureRepositoryHistoryInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryHistoryInterface: TargetReference {
		.feature(interface: .repositoryHistory)
	}
}

extension Target {
	public static var featureRepositoryHistoryTests: Target {
		.feature(
			tests: .repositoryHistory,
			factory: .init(
				destinations: .featureRepositoryHistoryTestsDestinations,
				bundlePrefix: .featureRepositoryHistoryTestsBundlePrefix,
				deploymentTargets: .featureRepositoryHistoryTestsDeploymentTargets,
				infoPlist: .featureRepositoryHistoryTestsInfoPlist,
				scripts: .featureRepositoryHistoryTestsTargetScripts,
				dependencies: .featureRepositoryHistoryTestsDependencies,
				settings: .featureRepositoryHistoryTestsSettings,
				coreDataModels: .featureRepositoryHistoryTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryHistoryTests: TargetReference {
		.feature(tests: .repositoryHistory)
	}
}
