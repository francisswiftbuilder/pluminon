// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreRepositorySearch: Target {
		.core(
			implements: .repositorySearch,
			factory: .init(
				destinations: .coreRepositorySearchDestinations,
				bundlePrefix: .coreRepositorySearchBundlePrefix,
				deploymentTargets: .coreRepositorySearchDeploymentTargets,
				infoPlist: .coreRepositorySearchInfoPlist,
				scripts: .coreRepositorySearchTargetScripts,
				dependencies: .coreRepositorySearchDependencies,
				settings: .coreRepositorySearchSettings,
				coreDataModels: .coreRepositorySearchCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositorySearch: TargetReference {
		.core(implements: .repositorySearch)
	}
}

extension Target {
	public static var coreRepositorySearchInterface: Target {
		.core(
			interface: .repositorySearch,
			factory: .init(
				destinations: .coreRepositorySearchInterfaceDestinations,
				bundlePrefix: .coreRepositorySearchInterfaceBundlePrefix,
				deploymentTargets: .coreRepositorySearchInterfaceDeploymentTargets,
				infoPlist: .coreRepositorySearchInterfaceInfoPlist,
				scripts: .coreRepositorySearchInterfaceTargetScripts,
				dependencies: .coreRepositorySearchInterfaceDependencies,
				settings: .coreRepositorySearchInterfaceSettings,
				coreDataModels: .coreRepositorySearchInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositorySearchInterface: TargetReference {
		.core(interface: .repositorySearch)
	}
}

extension Target {
	public static var coreRepositorySearchTests: Target {
		.core(
			tests: .repositorySearch,
			factory: .init(
				destinations: .coreRepositorySearchTestsDestinations,
				bundlePrefix: .coreRepositorySearchTestsBundlePrefix,
				deploymentTargets: .coreRepositorySearchTestsDeploymentTargets,
				infoPlist: .coreRepositorySearchTestsInfoPlist,
				scripts: .coreRepositorySearchTestsTargetScripts,
				dependencies: .coreRepositorySearchTestsDependencies,
				settings: .coreRepositorySearchTestsSettings,
				coreDataModels: .coreRepositorySearchTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositorySearchTests: TargetReference {
		.core(tests: .repositorySearch)
	}
}
