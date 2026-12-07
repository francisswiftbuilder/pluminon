// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryStashes: Target {
		.feature(
			implements: .repositoryStashes,
			factory: .init(
				destinations: .featureRepositoryStashesDestinations,
				bundlePrefix: .featureRepositoryStashesBundlePrefix,
				deploymentTargets: .featureRepositoryStashesDeploymentTargets,
				infoPlist: .featureRepositoryStashesInfoPlist,
				scripts: .featureRepositoryStashesTargetScripts,
				dependencies: .featureRepositoryStashesDependencies,
				settings: .featureRepositoryStashesSettings,
				coreDataModels: .featureRepositoryStashesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryStashes: TargetReference {
		.feature(implements: .repositoryStashes)
	}
}

extension Target {
	public static var featureRepositoryStashesInterface: Target {
		.feature(
			interface: .repositoryStashes,
			factory: .init(
				destinations: .featureRepositoryStashesInterfaceDestinations,
				bundlePrefix: .featureRepositoryStashesInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryStashesInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryStashesInterfaceInfoPlist,
				scripts: .featureRepositoryStashesInterfaceTargetScripts,
				dependencies: .featureRepositoryStashesInterfaceDependencies,
				settings: .featureRepositoryStashesInterfaceSettings,
				coreDataModels: .featureRepositoryStashesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryStashesInterface: TargetReference {
		.feature(interface: .repositoryStashes)
	}
}

extension Target {
	public static var featureRepositoryStashesTests: Target {
		.feature(
			tests: .repositoryStashes,
			factory: .init(
				destinations: .featureRepositoryStashesTestsDestinations,
				bundlePrefix: .featureRepositoryStashesTestsBundlePrefix,
				deploymentTargets: .featureRepositoryStashesTestsDeploymentTargets,
				infoPlist: .featureRepositoryStashesTestsInfoPlist,
				scripts: .featureRepositoryStashesTestsTargetScripts,
				dependencies: .featureRepositoryStashesTestsDependencies,
				settings: .featureRepositoryStashesTestsSettings,
				coreDataModels: .featureRepositoryStashesTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryStashesTests: TargetReference {
		.feature(tests: .repositoryStashes)
	}
}
