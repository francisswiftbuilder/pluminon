// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataGitHub: Target {
		.data(
			implements: .gitHub,
			factory: .init(
				destinations: .dataGitHubDestinations,
				bundlePrefix: .dataGitHubBundlePrefix,
				deploymentTargets: .dataGitHubDeploymentTargets,
				infoPlist: .dataGitHubInfoPlist,
				scripts: .dataGitHubTargetScripts,
				dependencies: .dataGitHubDependencies,
				settings: .dataGitHubSettings,
				coreDataModels: .dataGitHubCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataGitHub: TargetReference {
		.data(implements: .gitHub)
	}
}

extension Target {
	public static var dataGitHubInterface: Target {
		.data(
			interface: .gitHub,
			factory: .init(
				destinations: .dataGitHubInterfaceDestinations,
				bundlePrefix: .dataGitHubInterfaceBundlePrefix,
				deploymentTargets: .dataGitHubInterfaceDeploymentTargets,
				infoPlist: .dataGitHubInterfaceInfoPlist,
				scripts: .dataGitHubInterfaceTargetScripts,
				dependencies: .dataGitHubInterfaceDependencies,
				settings: .dataGitHubInterfaceSettings,
				coreDataModels: .dataGitHubInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataGitHubInterface: TargetReference {
		.data(interface: .gitHub)
	}
}

extension Target {
	public static var dataGitHubTests: Target {
		.data(
			tests: .gitHub,
			factory: .init(
				destinations: .dataGitHubTestsDestinations,
				bundlePrefix: .dataGitHubTestsBundlePrefix,
				deploymentTargets: .dataGitHubTestsDeploymentTargets,
				infoPlist: .dataGitHubTestsInfoPlist,
				scripts: .dataGitHubTestsTargetScripts,
				dependencies: .dataGitHubTestsDependencies,
				settings: .dataGitHubTestsSettings,
				coreDataModels: .dataGitHubTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataGitHubTests: TargetReference {
		.data(tests: .gitHub)
	}
}
