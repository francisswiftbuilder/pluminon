// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var sharedGitErrorInterface: Target {
		.shared(
			interface: .gitError,
			factory: .init(
				destinations: .sharedGitErrorInterfaceDestinations,
				bundlePrefix: .sharedGitErrorInterfaceBundlePrefix,
				deploymentTargets: .sharedGitErrorInterfaceDeploymentTargets,
				infoPlist: .sharedGitErrorInterfaceInfoPlist,
				scripts: .sharedGitErrorInterfaceTargetScripts,
				dependencies: .sharedGitErrorInterfaceDependencies,
				settings: .sharedGitErrorInterfaceSettings,
				coreDataModels: .sharedGitErrorInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var sharedGitErrorInterface: TargetReference {
		.shared(interface: .gitError)
	}
}
