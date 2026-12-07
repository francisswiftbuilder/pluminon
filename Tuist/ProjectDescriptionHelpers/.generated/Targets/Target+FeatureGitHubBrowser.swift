// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureGitHubBrowser: Target {
		.feature(
			implements: .gitHubBrowser,
			factory: .init(
				destinations: .featureGitHubBrowserDestinations,
				bundlePrefix: .featureGitHubBrowserBundlePrefix,
				deploymentTargets: .featureGitHubBrowserDeploymentTargets,
				infoPlist: .featureGitHubBrowserInfoPlist,
				scripts: .featureGitHubBrowserTargetScripts,
				dependencies: .featureGitHubBrowserDependencies,
				settings: .featureGitHubBrowserSettings,
				coreDataModels: .featureGitHubBrowserCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureGitHubBrowser: TargetReference {
		.feature(implements: .gitHubBrowser)
	}
}

extension Target {
	public static var featureGitHubBrowserInterface: Target {
		.feature(
			interface: .gitHubBrowser,
			factory: .init(
				destinations: .featureGitHubBrowserInterfaceDestinations,
				bundlePrefix: .featureGitHubBrowserInterfaceBundlePrefix,
				deploymentTargets: .featureGitHubBrowserInterfaceDeploymentTargets,
				infoPlist: .featureGitHubBrowserInterfaceInfoPlist,
				scripts: .featureGitHubBrowserInterfaceTargetScripts,
				dependencies: .featureGitHubBrowserInterfaceDependencies,
				settings: .featureGitHubBrowserInterfaceSettings,
				coreDataModels: .featureGitHubBrowserInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureGitHubBrowserInterface: TargetReference {
		.feature(interface: .gitHubBrowser)
	}
}
