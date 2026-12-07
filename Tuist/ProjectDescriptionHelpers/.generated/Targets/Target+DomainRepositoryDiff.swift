// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryDiff: Target {
		.domain(
			implements: .repositoryDiff,
			factory: .init(
				destinations: .domainRepositoryDiffDestinations,
				bundlePrefix: .domainRepositoryDiffBundlePrefix,
				deploymentTargets: .domainRepositoryDiffDeploymentTargets,
				infoPlist: .domainRepositoryDiffInfoPlist,
				scripts: .domainRepositoryDiffTargetScripts,
				dependencies: .domainRepositoryDiffDependencies,
				settings: .domainRepositoryDiffSettings,
				coreDataModels: .domainRepositoryDiffCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryDiff: TargetReference {
		.domain(implements: .repositoryDiff)
	}
}

extension Target {
	public static var domainRepositoryDiffInterface: Target {
		.domain(
			interface: .repositoryDiff,
			factory: .init(
				destinations: .domainRepositoryDiffInterfaceDestinations,
				bundlePrefix: .domainRepositoryDiffInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryDiffInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryDiffInterfaceInfoPlist,
				scripts: .domainRepositoryDiffInterfaceTargetScripts,
				dependencies: .domainRepositoryDiffInterfaceDependencies,
				settings: .domainRepositoryDiffInterfaceSettings,
				coreDataModels: .domainRepositoryDiffInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryDiffInterface: TargetReference {
		.domain(interface: .repositoryDiff)
	}
}
