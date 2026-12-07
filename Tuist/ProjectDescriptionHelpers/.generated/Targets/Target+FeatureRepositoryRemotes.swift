// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryRemotes: Target {
		.feature(
			implements: .repositoryRemotes,
			factory: .init(
				destinations: .featureRepositoryRemotesDestinations,
				bundlePrefix: .featureRepositoryRemotesBundlePrefix,
				deploymentTargets: .featureRepositoryRemotesDeploymentTargets,
				infoPlist: .featureRepositoryRemotesInfoPlist,
				scripts: .featureRepositoryRemotesTargetScripts,
				dependencies: .featureRepositoryRemotesDependencies,
				settings: .featureRepositoryRemotesSettings,
				coreDataModels: .featureRepositoryRemotesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryRemotes: TargetReference {
		.feature(implements: .repositoryRemotes)
	}
}

extension Target {
	public static var featureRepositoryRemotesInterface: Target {
		.feature(
			interface: .repositoryRemotes,
			factory: .init(
				destinations: .featureRepositoryRemotesInterfaceDestinations,
				bundlePrefix: .featureRepositoryRemotesInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryRemotesInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryRemotesInterfaceInfoPlist,
				scripts: .featureRepositoryRemotesInterfaceTargetScripts,
				dependencies: .featureRepositoryRemotesInterfaceDependencies,
				settings: .featureRepositoryRemotesInterfaceSettings,
				coreDataModels: .featureRepositoryRemotesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryRemotesInterface: TargetReference {
		.feature(interface: .repositoryRemotes)
	}
}
