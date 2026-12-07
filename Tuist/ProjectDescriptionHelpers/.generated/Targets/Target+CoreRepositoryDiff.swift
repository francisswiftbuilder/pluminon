// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreRepositoryDiff: Target {
		.core(
			implements: .repositoryDiff,
			factory: .init(
				destinations: .coreRepositoryDiffDestinations,
				bundlePrefix: .coreRepositoryDiffBundlePrefix,
				deploymentTargets: .coreRepositoryDiffDeploymentTargets,
				infoPlist: .coreRepositoryDiffInfoPlist,
				scripts: .coreRepositoryDiffTargetScripts,
				dependencies: .coreRepositoryDiffDependencies,
				settings: .coreRepositoryDiffSettings,
				coreDataModels: .coreRepositoryDiffCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositoryDiff: TargetReference {
		.core(implements: .repositoryDiff)
	}
}

extension Target {
	public static var coreRepositoryDiffInterface: Target {
		.core(
			interface: .repositoryDiff,
			factory: .init(
				destinations: .coreRepositoryDiffInterfaceDestinations,
				bundlePrefix: .coreRepositoryDiffInterfaceBundlePrefix,
				deploymentTargets: .coreRepositoryDiffInterfaceDeploymentTargets,
				infoPlist: .coreRepositoryDiffInterfaceInfoPlist,
				scripts: .coreRepositoryDiffInterfaceTargetScripts,
				dependencies: .coreRepositoryDiffInterfaceDependencies,
				settings: .coreRepositoryDiffInterfaceSettings,
				coreDataModels: .coreRepositoryDiffInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositoryDiffInterface: TargetReference {
		.core(interface: .repositoryDiff)
	}
}

extension Target {
	public static var coreRepositoryDiffTests: Target {
		.core(
			tests: .repositoryDiff,
			factory: .init(
				destinations: .coreRepositoryDiffTestsDestinations,
				bundlePrefix: .coreRepositoryDiffTestsBundlePrefix,
				deploymentTargets: .coreRepositoryDiffTestsDeploymentTargets,
				infoPlist: .coreRepositoryDiffTestsInfoPlist,
				scripts: .coreRepositoryDiffTestsTargetScripts,
				dependencies: .coreRepositoryDiffTestsDependencies,
				settings: .coreRepositoryDiffTestsSettings,
				coreDataModels: .coreRepositoryDiffTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositoryDiffTests: TargetReference {
		.core(tests: .repositoryDiff)
	}
}
