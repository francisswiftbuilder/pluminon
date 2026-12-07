// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositorySidebar: Target {
		.feature(
			implements: .repositorySidebar,
			factory: .init(
				destinations: .featureRepositorySidebarDestinations,
				bundlePrefix: .featureRepositorySidebarBundlePrefix,
				deploymentTargets: .featureRepositorySidebarDeploymentTargets,
				infoPlist: .featureRepositorySidebarInfoPlist,
				scripts: .featureRepositorySidebarTargetScripts,
				dependencies: .featureRepositorySidebarDependencies,
				settings: .featureRepositorySidebarSettings,
				coreDataModels: .featureRepositorySidebarCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositorySidebar: TargetReference {
		.feature(implements: .repositorySidebar)
	}
}

extension Target {
	public static var featureRepositorySidebarInterface: Target {
		.feature(
			interface: .repositorySidebar,
			factory: .init(
				destinations: .featureRepositorySidebarInterfaceDestinations,
				bundlePrefix: .featureRepositorySidebarInterfaceBundlePrefix,
				deploymentTargets: .featureRepositorySidebarInterfaceDeploymentTargets,
				infoPlist: .featureRepositorySidebarInterfaceInfoPlist,
				scripts: .featureRepositorySidebarInterfaceTargetScripts,
				dependencies: .featureRepositorySidebarInterfaceDependencies,
				settings: .featureRepositorySidebarInterfaceSettings,
				coreDataModels: .featureRepositorySidebarInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositorySidebarInterface: TargetReference {
		.feature(interface: .repositorySidebar)
	}
}
