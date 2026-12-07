// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var sharedGitHubInterface: Target {
		.shared(
			interface: .gitHub,
			factory: .init(
				destinations: .sharedGitHubInterfaceDestinations,
				bundlePrefix: .sharedGitHubInterfaceBundlePrefix,
				deploymentTargets: .sharedGitHubInterfaceDeploymentTargets,
				infoPlist: .sharedGitHubInterfaceInfoPlist,
				scripts: .sharedGitHubInterfaceTargetScripts,
				dependencies: .sharedGitHubInterfaceDependencies,
				settings: .sharedGitHubInterfaceSettings,
				coreDataModels: .sharedGitHubInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var sharedGitHubInterface: TargetReference {
		.shared(interface: .gitHub)
	}
}
