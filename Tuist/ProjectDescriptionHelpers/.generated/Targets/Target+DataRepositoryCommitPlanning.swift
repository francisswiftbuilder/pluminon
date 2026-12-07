// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryCommitPlanning: Target {
		.data(
			implements: .repositoryCommitPlanning,
			factory: .init(
				destinations: .dataRepositoryCommitPlanningDestinations,
				bundlePrefix: .dataRepositoryCommitPlanningBundlePrefix,
				deploymentTargets: .dataRepositoryCommitPlanningDeploymentTargets,
				infoPlist: .dataRepositoryCommitPlanningInfoPlist,
				scripts: .dataRepositoryCommitPlanningTargetScripts,
				dependencies: .dataRepositoryCommitPlanningDependencies,
				settings: .dataRepositoryCommitPlanningSettings,
				coreDataModels: .dataRepositoryCommitPlanningCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryCommitPlanning: TargetReference {
		.data(implements: .repositoryCommitPlanning)
	}
}

extension Target {
	public static var dataRepositoryCommitPlanningInterface: Target {
		.data(
			interface: .repositoryCommitPlanning,
			factory: .init(
				destinations: .dataRepositoryCommitPlanningInterfaceDestinations,
				bundlePrefix: .dataRepositoryCommitPlanningInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryCommitPlanningInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryCommitPlanningInterfaceInfoPlist,
				scripts: .dataRepositoryCommitPlanningInterfaceTargetScripts,
				dependencies: .dataRepositoryCommitPlanningInterfaceDependencies,
				settings: .dataRepositoryCommitPlanningInterfaceSettings,
				coreDataModels: .dataRepositoryCommitPlanningInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryCommitPlanningInterface: TargetReference {
		.data(interface: .repositoryCommitPlanning)
	}
}
