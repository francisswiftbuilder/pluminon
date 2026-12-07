// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryCommitPlanning: Target {
		.domain(
			implements: .repositoryCommitPlanning,
			factory: .init(
				destinations: .domainRepositoryCommitPlanningDestinations,
				bundlePrefix: .domainRepositoryCommitPlanningBundlePrefix,
				deploymentTargets: .domainRepositoryCommitPlanningDeploymentTargets,
				infoPlist: .domainRepositoryCommitPlanningInfoPlist,
				scripts: .domainRepositoryCommitPlanningTargetScripts,
				dependencies: .domainRepositoryCommitPlanningDependencies,
				settings: .domainRepositoryCommitPlanningSettings,
				coreDataModels: .domainRepositoryCommitPlanningCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryCommitPlanning: TargetReference {
		.domain(implements: .repositoryCommitPlanning)
	}
}

extension Target {
	public static var domainRepositoryCommitPlanningInterface: Target {
		.domain(
			interface: .repositoryCommitPlanning,
			factory: .init(
				destinations: .domainRepositoryCommitPlanningInterfaceDestinations,
				bundlePrefix: .domainRepositoryCommitPlanningInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryCommitPlanningInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryCommitPlanningInterfaceInfoPlist,
				scripts: .domainRepositoryCommitPlanningInterfaceTargetScripts,
				dependencies: .domainRepositoryCommitPlanningInterfaceDependencies,
				settings: .domainRepositoryCommitPlanningInterfaceSettings,
				coreDataModels: .domainRepositoryCommitPlanningInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryCommitPlanningInterface: TargetReference {
		.domain(interface: .repositoryCommitPlanning)
	}
}
