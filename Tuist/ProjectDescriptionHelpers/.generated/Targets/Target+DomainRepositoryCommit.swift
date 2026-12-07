// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryCommit: Target {
		.domain(
			implements: .repositoryCommit,
			factory: .init(
				destinations: .domainRepositoryCommitDestinations,
				bundlePrefix: .domainRepositoryCommitBundlePrefix,
				deploymentTargets: .domainRepositoryCommitDeploymentTargets,
				infoPlist: .domainRepositoryCommitInfoPlist,
				scripts: .domainRepositoryCommitTargetScripts,
				dependencies: .domainRepositoryCommitDependencies,
				settings: .domainRepositoryCommitSettings,
				coreDataModels: .domainRepositoryCommitCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryCommit: TargetReference {
		.domain(implements: .repositoryCommit)
	}
}

extension Target {
	public static var domainRepositoryCommitInterface: Target {
		.domain(
			interface: .repositoryCommit,
			factory: .init(
				destinations: .domainRepositoryCommitInterfaceDestinations,
				bundlePrefix: .domainRepositoryCommitInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryCommitInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryCommitInterfaceInfoPlist,
				scripts: .domainRepositoryCommitInterfaceTargetScripts,
				dependencies: .domainRepositoryCommitInterfaceDependencies,
				settings: .domainRepositoryCommitInterfaceSettings,
				coreDataModels: .domainRepositoryCommitInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryCommitInterface: TargetReference {
		.domain(interface: .repositoryCommit)
	}
}
