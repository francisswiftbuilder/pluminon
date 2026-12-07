// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreRuntimeConfiguration: Target {
		.core(
			implements: .runtimeConfiguration,
			factory: .init(
				destinations: .coreRuntimeConfigurationDestinations,
				bundlePrefix: .coreRuntimeConfigurationBundlePrefix,
				deploymentTargets: .coreRuntimeConfigurationDeploymentTargets,
				infoPlist: .coreRuntimeConfigurationInfoPlist,
				scripts: .coreRuntimeConfigurationTargetScripts,
				dependencies: .coreRuntimeConfigurationDependencies,
				settings: .coreRuntimeConfigurationSettings,
				coreDataModels: .coreRuntimeConfigurationCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRuntimeConfiguration: TargetReference {
		.core(implements: .runtimeConfiguration)
	}
}

extension Target {
	public static var coreRuntimeConfigurationInterface: Target {
		.core(
			interface: .runtimeConfiguration,
			factory: .init(
				destinations: .coreRuntimeConfigurationInterfaceDestinations,
				bundlePrefix: .coreRuntimeConfigurationInterfaceBundlePrefix,
				deploymentTargets: .coreRuntimeConfigurationInterfaceDeploymentTargets,
				infoPlist: .coreRuntimeConfigurationInterfaceInfoPlist,
				scripts: .coreRuntimeConfigurationInterfaceTargetScripts,
				dependencies: .coreRuntimeConfigurationInterfaceDependencies,
				settings: .coreRuntimeConfigurationInterfaceSettings,
				coreDataModels: .coreRuntimeConfigurationInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreRuntimeConfigurationInterface: TargetReference {
		.core(interface: .runtimeConfiguration)
	}
}
