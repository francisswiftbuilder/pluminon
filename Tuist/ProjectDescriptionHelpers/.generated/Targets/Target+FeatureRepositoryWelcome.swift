// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryWelcome: Target {
		.feature(
			implements: .repositoryWelcome,
			factory: .init(
				destinations: .featureRepositoryWelcomeDestinations,
				bundlePrefix: .featureRepositoryWelcomeBundlePrefix,
				deploymentTargets: .featureRepositoryWelcomeDeploymentTargets,
				infoPlist: .featureRepositoryWelcomeInfoPlist,
				scripts: .featureRepositoryWelcomeTargetScripts,
				dependencies: .featureRepositoryWelcomeDependencies,
				settings: .featureRepositoryWelcomeSettings,
				coreDataModels: .featureRepositoryWelcomeCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryWelcome: TargetReference {
		.feature(implements: .repositoryWelcome)
	}
}

extension Target {
	public static var featureRepositoryWelcomeInterface: Target {
		.feature(
			interface: .repositoryWelcome,
			factory: .init(
				destinations: .featureRepositoryWelcomeInterfaceDestinations,
				bundlePrefix: .featureRepositoryWelcomeInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryWelcomeInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryWelcomeInterfaceInfoPlist,
				scripts: .featureRepositoryWelcomeInterfaceTargetScripts,
				dependencies: .featureRepositoryWelcomeInterfaceDependencies,
				settings: .featureRepositoryWelcomeInterfaceSettings,
				coreDataModels: .featureRepositoryWelcomeInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryWelcomeInterface: TargetReference {
		.feature(interface: .repositoryWelcome)
	}
}
