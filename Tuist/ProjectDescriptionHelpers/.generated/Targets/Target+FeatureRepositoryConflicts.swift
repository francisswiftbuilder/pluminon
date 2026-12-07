// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryConflicts: Target {
		.feature(
			implements: .repositoryConflicts,
			factory: .init(
				destinations: .featureRepositoryConflictsDestinations,
				bundlePrefix: .featureRepositoryConflictsBundlePrefix,
				deploymentTargets: .featureRepositoryConflictsDeploymentTargets,
				infoPlist: .featureRepositoryConflictsInfoPlist,
				scripts: .featureRepositoryConflictsTargetScripts,
				dependencies: .featureRepositoryConflictsDependencies,
				settings: .featureRepositoryConflictsSettings,
				coreDataModels: .featureRepositoryConflictsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryConflicts: TargetReference {
		.feature(implements: .repositoryConflicts)
	}
}

extension Target {
	public static var featureRepositoryConflictsInterface: Target {
		.feature(
			interface: .repositoryConflicts,
			factory: .init(
				destinations: .featureRepositoryConflictsInterfaceDestinations,
				bundlePrefix: .featureRepositoryConflictsInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryConflictsInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryConflictsInterfaceInfoPlist,
				scripts: .featureRepositoryConflictsInterfaceTargetScripts,
				dependencies: .featureRepositoryConflictsInterfaceDependencies,
				settings: .featureRepositoryConflictsInterfaceSettings,
				coreDataModels: .featureRepositoryConflictsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryConflictsInterface: TargetReference {
		.feature(interface: .repositoryConflicts)
	}
}
