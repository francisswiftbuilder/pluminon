// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreRepositoryUI: Target {
		.core(
			implements: .repositoryUI,
			factory: .init(
				destinations: .coreRepositoryUIDestinations,
				bundlePrefix: .coreRepositoryUIBundlePrefix,
				deploymentTargets: .coreRepositoryUIDeploymentTargets,
				infoPlist: .coreRepositoryUIInfoPlist,
				scripts: .coreRepositoryUITargetScripts,
				dependencies: .coreRepositoryUIDependencies,
				settings: .coreRepositoryUISettings,
				coreDataModels: .coreRepositoryUICoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositoryUI: TargetReference {
		.core(implements: .repositoryUI)
	}
}

extension Target {
	public static var coreRepositoryUIInterface: Target {
		.core(
			interface: .repositoryUI,
			factory: .init(
				destinations: .coreRepositoryUIInterfaceDestinations,
				bundlePrefix: .coreRepositoryUIInterfaceBundlePrefix,
				deploymentTargets: .coreRepositoryUIInterfaceDeploymentTargets,
				infoPlist: .coreRepositoryUIInterfaceInfoPlist,
				scripts: .coreRepositoryUIInterfaceTargetScripts,
				dependencies: .coreRepositoryUIInterfaceDependencies,
				settings: .coreRepositoryUIInterfaceSettings,
				coreDataModels: .coreRepositoryUIInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRepositoryUIInterface: TargetReference {
		.core(interface: .repositoryUI)
	}
}
