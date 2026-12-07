// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureSettings: Target {
		.feature(
			implements: .settings,
			factory: .init(
				destinations: .featureSettingsDestinations,
				bundlePrefix: .featureSettingsBundlePrefix,
				deploymentTargets: .featureSettingsDeploymentTargets,
				infoPlist: .featureSettingsInfoPlist,
				scripts: .featureSettingsTargetScripts,
				dependencies: .featureSettingsDependencies,
				settings: .featureSettingsSettings,
				coreDataModels: .featureSettingsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureSettings: TargetReference {
		.feature(implements: .settings)
	}
}

extension Target {
	public static var featureSettingsInterface: Target {
		.feature(
			interface: .settings,
			factory: .init(
				destinations: .featureSettingsInterfaceDestinations,
				bundlePrefix: .featureSettingsInterfaceBundlePrefix,
				deploymentTargets: .featureSettingsInterfaceDeploymentTargets,
				infoPlist: .featureSettingsInterfaceInfoPlist,
				scripts: .featureSettingsInterfaceTargetScripts,
				dependencies: .featureSettingsInterfaceDependencies,
				settings: .featureSettingsInterfaceSettings,
				coreDataModels: .featureSettingsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureSettingsInterface: TargetReference {
		.feature(interface: .settings)
	}
}
