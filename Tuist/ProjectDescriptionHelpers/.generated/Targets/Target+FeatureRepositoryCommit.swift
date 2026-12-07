// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryCommit: Target {
		.feature(
			implements: .repositoryCommit,
			factory: .init(
				destinations: .featureRepositoryCommitDestinations,
				bundlePrefix: .featureRepositoryCommitBundlePrefix,
				deploymentTargets: .featureRepositoryCommitDeploymentTargets,
				infoPlist: .featureRepositoryCommitInfoPlist,
				scripts: .featureRepositoryCommitTargetScripts,
				dependencies: .featureRepositoryCommitDependencies,
				settings: .featureRepositoryCommitSettings,
				coreDataModels: .featureRepositoryCommitCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryCommit: TargetReference {
		.feature(implements: .repositoryCommit)
	}
}

extension Target {
	public static var featureRepositoryCommitInterface: Target {
		.feature(
			interface: .repositoryCommit,
			factory: .init(
				destinations: .featureRepositoryCommitInterfaceDestinations,
				bundlePrefix: .featureRepositoryCommitInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryCommitInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryCommitInterfaceInfoPlist,
				scripts: .featureRepositoryCommitInterfaceTargetScripts,
				dependencies: .featureRepositoryCommitInterfaceDependencies,
				settings: .featureRepositoryCommitInterfaceSettings,
				coreDataModels: .featureRepositoryCommitInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryCommitInterface: TargetReference {
		.feature(interface: .repositoryCommit)
	}
}
