// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var sharedGitDiffInterface: Target {
		.shared(
			interface: .gitDiff,
			factory: .init(
				destinations: .sharedGitDiffInterfaceDestinations,
				bundlePrefix: .sharedGitDiffInterfaceBundlePrefix,
				deploymentTargets: .sharedGitDiffInterfaceDeploymentTargets,
				infoPlist: .sharedGitDiffInterfaceInfoPlist,
				scripts: .sharedGitDiffInterfaceTargetScripts,
				dependencies: .sharedGitDiffInterfaceDependencies,
				settings: .sharedGitDiffInterfaceSettings,
				coreDataModels: .sharedGitDiffInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var sharedGitDiffInterface: TargetReference {
		.shared(interface: .gitDiff)
	}
}
