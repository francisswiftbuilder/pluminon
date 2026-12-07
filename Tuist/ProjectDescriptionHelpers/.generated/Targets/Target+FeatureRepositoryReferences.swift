// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryReferences: Target {
		.feature(
			implements: .repositoryReferences,
			factory: .init(
				destinations: .featureRepositoryReferencesDestinations,
				bundlePrefix: .featureRepositoryReferencesBundlePrefix,
				deploymentTargets: .featureRepositoryReferencesDeploymentTargets,
				infoPlist: .featureRepositoryReferencesInfoPlist,
				scripts: .featureRepositoryReferencesTargetScripts,
				dependencies: .featureRepositoryReferencesDependencies,
				settings: .featureRepositoryReferencesSettings,
				coreDataModels: .featureRepositoryReferencesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryReferences: TargetReference {
		.feature(implements: .repositoryReferences)
	}
}

extension Target {
	public static var featureRepositoryReferencesInterface: Target {
		.feature(
			interface: .repositoryReferences,
			factory: .init(
				destinations: .featureRepositoryReferencesInterfaceDestinations,
				bundlePrefix: .featureRepositoryReferencesInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryReferencesInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryReferencesInterfaceInfoPlist,
				scripts: .featureRepositoryReferencesInterfaceTargetScripts,
				dependencies: .featureRepositoryReferencesInterfaceDependencies,
				settings: .featureRepositoryReferencesInterfaceSettings,
				coreDataModels: .featureRepositoryReferencesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryReferencesInterface: TargetReference {
		.feature(interface: .repositoryReferences)
	}
}
