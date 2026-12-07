// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositorySync: Target {
		.feature(
			implements: .repositorySync,
			factory: .init(
				destinations: .featureRepositorySyncDestinations,
				bundlePrefix: .featureRepositorySyncBundlePrefix,
				deploymentTargets: .featureRepositorySyncDeploymentTargets,
				infoPlist: .featureRepositorySyncInfoPlist,
				scripts: .featureRepositorySyncTargetScripts,
				dependencies: .featureRepositorySyncDependencies,
				settings: .featureRepositorySyncSettings,
				coreDataModels: .featureRepositorySyncCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositorySync: TargetReference {
		.feature(implements: .repositorySync)
	}
}

extension Target {
	public static var featureRepositorySyncInterface: Target {
		.feature(
			interface: .repositorySync,
			factory: .init(
				destinations: .featureRepositorySyncInterfaceDestinations,
				bundlePrefix: .featureRepositorySyncInterfaceBundlePrefix,
				deploymentTargets: .featureRepositorySyncInterfaceDeploymentTargets,
				infoPlist: .featureRepositorySyncInterfaceInfoPlist,
				scripts: .featureRepositorySyncInterfaceTargetScripts,
				dependencies: .featureRepositorySyncInterfaceDependencies,
				settings: .featureRepositorySyncInterfaceSettings,
				coreDataModels: .featureRepositorySyncInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositorySyncInterface: TargetReference {
		.feature(interface: .repositorySync)
	}
}
