// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryDiff: Target {
		.data(
			implements: .repositoryDiff,
			factory: .init(
				destinations: .dataRepositoryDiffDestinations,
				bundlePrefix: .dataRepositoryDiffBundlePrefix,
				deploymentTargets: .dataRepositoryDiffDeploymentTargets,
				infoPlist: .dataRepositoryDiffInfoPlist,
				scripts: .dataRepositoryDiffTargetScripts,
				dependencies: .dataRepositoryDiffDependencies,
				settings: .dataRepositoryDiffSettings,
				coreDataModels: .dataRepositoryDiffCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryDiff: TargetReference {
		.data(implements: .repositoryDiff)
	}
}

extension Target {
	public static var dataRepositoryDiffInterface: Target {
		.data(
			interface: .repositoryDiff,
			factory: .init(
				destinations: .dataRepositoryDiffInterfaceDestinations,
				bundlePrefix: .dataRepositoryDiffInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryDiffInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryDiffInterfaceInfoPlist,
				scripts: .dataRepositoryDiffInterfaceTargetScripts,
				dependencies: .dataRepositoryDiffInterfaceDependencies,
				settings: .dataRepositoryDiffInterfaceSettings,
				coreDataModels: .dataRepositoryDiffInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryDiffInterface: TargetReference {
		.data(interface: .repositoryDiff)
	}
}
