// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryCommitPlanning: Target {
		.feature(
			implements: .repositoryCommitPlanning,
			factory: .init(
				destinations: .featureRepositoryCommitPlanningDestinations,
				bundlePrefix: .featureRepositoryCommitPlanningBundlePrefix,
				deploymentTargets: .featureRepositoryCommitPlanningDeploymentTargets,
				infoPlist: .featureRepositoryCommitPlanningInfoPlist,
				scripts: .featureRepositoryCommitPlanningTargetScripts,
				dependencies: .featureRepositoryCommitPlanningDependencies,
				settings: .featureRepositoryCommitPlanningSettings,
				coreDataModels: .featureRepositoryCommitPlanningCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryCommitPlanning: TargetReference {
		.feature(implements: .repositoryCommitPlanning)
	}
}

extension Target {
	public static var featureRepositoryCommitPlanningInterface: Target {
		.feature(
			interface: .repositoryCommitPlanning,
			factory: .init(
				destinations: .featureRepositoryCommitPlanningInterfaceDestinations,
				bundlePrefix: .featureRepositoryCommitPlanningInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryCommitPlanningInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryCommitPlanningInterfaceInfoPlist,
				scripts: .featureRepositoryCommitPlanningInterfaceTargetScripts,
				dependencies: .featureRepositoryCommitPlanningInterfaceDependencies,
				settings: .featureRepositoryCommitPlanningInterfaceSettings,
				coreDataModels: .featureRepositoryCommitPlanningInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryCommitPlanningInterface: TargetReference {
		.feature(interface: .repositoryCommitPlanning)
	}
}
