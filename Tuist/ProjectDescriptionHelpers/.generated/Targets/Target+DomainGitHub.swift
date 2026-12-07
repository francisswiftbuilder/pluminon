// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainGitHubInterface: Target {
		.domain(
			interface: .gitHub,
			factory: .init(
				destinations: .domainGitHubInterfaceDestinations,
				bundlePrefix: .domainGitHubInterfaceBundlePrefix,
				deploymentTargets: .domainGitHubInterfaceDeploymentTargets,
				infoPlist: .domainGitHubInterfaceInfoPlist,
				scripts: .domainGitHubInterfaceTargetScripts,
				dependencies: .domainGitHubInterfaceDependencies,
				settings: .domainGitHubInterfaceSettings,
				coreDataModels: .domainGitHubInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainGitHubInterface: TargetReference {
		.domain(interface: .gitHub)
	}
}
