// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var coreFileMonitoring: Target {
		.core(
			implements: .fileMonitoring,
			factory: .init(
				destinations: .coreFileMonitoringDestinations,
				bundlePrefix: .coreFileMonitoringBundlePrefix,
				deploymentTargets: .coreFileMonitoringDeploymentTargets,
				infoPlist: .coreFileMonitoringInfoPlist,
				scripts: .coreFileMonitoringTargetScripts,
				dependencies: .coreFileMonitoringDependencies,
				settings: .coreFileMonitoringSettings,
				coreDataModels: .coreFileMonitoringCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreFileMonitoring: TargetReference {
		.core(implements: .fileMonitoring)
	}
}

extension Target {
	public static var coreFileMonitoringInterface: Target {
		.core(
			interface: .fileMonitoring,
			factory: .init(
				destinations: .coreFileMonitoringInterfaceDestinations,
				bundlePrefix: .coreFileMonitoringInterfaceBundlePrefix,
				deploymentTargets: .coreFileMonitoringInterfaceDeploymentTargets,
				infoPlist: .coreFileMonitoringInterfaceInfoPlist,
				scripts: .coreFileMonitoringInterfaceTargetScripts,
				dependencies: .coreFileMonitoringInterfaceDependencies,
				settings: .coreFileMonitoringInterfaceSettings,
				coreDataModels: .coreFileMonitoringInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreFileMonitoringInterface: TargetReference {
		.core(interface: .fileMonitoring)
	}
}

extension Target {
	public static var coreFileMonitoringTests: Target {
		.core(
			tests: .fileMonitoring,
			factory: .init(
				destinations: .coreFileMonitoringTestsDestinations,
				bundlePrefix: .coreFileMonitoringTestsBundlePrefix,
				deploymentTargets: .coreFileMonitoringTestsDeploymentTargets,
				infoPlist: .coreFileMonitoringTestsInfoPlist,
				scripts: .coreFileMonitoringTestsTargetScripts,
				dependencies: .coreFileMonitoringTestsDependencies,
				settings: .coreFileMonitoringTestsSettings,
				coreDataModels: .coreFileMonitoringTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var coreFileMonitoringTests: TargetReference {
		.core(tests: .fileMonitoring)
	}
}
