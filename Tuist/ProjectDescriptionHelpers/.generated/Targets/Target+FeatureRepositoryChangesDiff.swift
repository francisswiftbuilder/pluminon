// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryChangesDiff: Target {
		.feature(
			implements: .repositoryChangesDiff,
			factory: .init(
				destinations: .featureRepositoryChangesDiffDestinations,
				bundlePrefix: .featureRepositoryChangesDiffBundlePrefix,
				deploymentTargets: .featureRepositoryChangesDiffDeploymentTargets,
				infoPlist: .featureRepositoryChangesDiffInfoPlist,
				scripts: .featureRepositoryChangesDiffTargetScripts,
				dependencies: .featureRepositoryChangesDiffDependencies,
				settings: .featureRepositoryChangesDiffSettings,
				coreDataModels: .featureRepositoryChangesDiffCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryChangesDiff: TargetReference {
		.feature(implements: .repositoryChangesDiff)
	}
}

extension Target {
	public static var featureRepositoryChangesDiffInterface: Target {
		.feature(
			interface: .repositoryChangesDiff,
			factory: .init(
				destinations: .featureRepositoryChangesDiffInterfaceDestinations,
				bundlePrefix: .featureRepositoryChangesDiffInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryChangesDiffInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryChangesDiffInterfaceInfoPlist,
				scripts: .featureRepositoryChangesDiffInterfaceTargetScripts,
				dependencies: .featureRepositoryChangesDiffInterfaceDependencies,
				settings: .featureRepositoryChangesDiffInterfaceSettings,
				coreDataModels: .featureRepositoryChangesDiffInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryChangesDiffInterface: TargetReference {
		.feature(interface: .repositoryChangesDiff)
	}
}
