// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryCommit: Target {
		.data(
			implements: .repositoryCommit,
			factory: .init(
				destinations: .dataRepositoryCommitDestinations,
				bundlePrefix: .dataRepositoryCommitBundlePrefix,
				deploymentTargets: .dataRepositoryCommitDeploymentTargets,
				infoPlist: .dataRepositoryCommitInfoPlist,
				scripts: .dataRepositoryCommitTargetScripts,
				dependencies: .dataRepositoryCommitDependencies,
				settings: .dataRepositoryCommitSettings,
				coreDataModels: .dataRepositoryCommitCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryCommit: TargetReference {
		.data(implements: .repositoryCommit)
	}
}

extension Target {
	public static var dataRepositoryCommitInterface: Target {
		.data(
			interface: .repositoryCommit,
			factory: .init(
				destinations: .dataRepositoryCommitInterfaceDestinations,
				bundlePrefix: .dataRepositoryCommitInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryCommitInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryCommitInterfaceInfoPlist,
				scripts: .dataRepositoryCommitInterfaceTargetScripts,
				dependencies: .dataRepositoryCommitInterfaceDependencies,
				settings: .dataRepositoryCommitInterfaceSettings,
				coreDataModels: .dataRepositoryCommitInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryCommitInterface: TargetReference {
		.data(interface: .repositoryCommit)
	}
}
