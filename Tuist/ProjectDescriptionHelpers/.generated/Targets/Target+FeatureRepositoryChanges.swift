// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryChanges: Target {
		.feature(
			implements: .repositoryChanges,
			factory: .init(
				destinations: .featureRepositoryChangesDestinations,
				bundlePrefix: .featureRepositoryChangesBundlePrefix,
				deploymentTargets: .featureRepositoryChangesDeploymentTargets,
				infoPlist: .featureRepositoryChangesInfoPlist,
				scripts: .featureRepositoryChangesTargetScripts,
				dependencies: .featureRepositoryChangesDependencies,
				settings: .featureRepositoryChangesSettings,
				coreDataModels: .featureRepositoryChangesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryChanges: TargetReference {
		.feature(implements: .repositoryChanges)
	}
}

extension Target {
	public static var featureRepositoryChangesInterface: Target {
		.feature(
			interface: .repositoryChanges,
			factory: .init(
				destinations: .featureRepositoryChangesInterfaceDestinations,
				bundlePrefix: .featureRepositoryChangesInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryChangesInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryChangesInterfaceInfoPlist,
				scripts: .featureRepositoryChangesInterfaceTargetScripts,
				dependencies: .featureRepositoryChangesInterfaceDependencies,
				settings: .featureRepositoryChangesInterfaceSettings,
				coreDataModels: .featureRepositoryChangesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryChangesInterface: TargetReference {
		.feature(interface: .repositoryChanges)
	}
}
