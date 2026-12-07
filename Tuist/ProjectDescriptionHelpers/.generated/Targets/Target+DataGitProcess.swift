// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataGitProcess: Target {
		.data(
			implements: .gitProcess,
			factory: .init(
				destinations: .dataGitProcessDestinations,
				bundlePrefix: .dataGitProcessBundlePrefix,
				deploymentTargets: .dataGitProcessDeploymentTargets,
				infoPlist: .dataGitProcessInfoPlist,
				scripts: .dataGitProcessTargetScripts,
				dependencies: .dataGitProcessDependencies,
				settings: .dataGitProcessSettings,
				coreDataModels: .dataGitProcessCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataGitProcess: TargetReference {
		.data(implements: .gitProcess)
	}
}

extension Target {
	public static var dataGitProcessInterface: Target {
		.data(
			interface: .gitProcess,
			factory: .init(
				destinations: .dataGitProcessInterfaceDestinations,
				bundlePrefix: .dataGitProcessInterfaceBundlePrefix,
				deploymentTargets: .dataGitProcessInterfaceDeploymentTargets,
				infoPlist: .dataGitProcessInterfaceInfoPlist,
				scripts: .dataGitProcessInterfaceTargetScripts,
				dependencies: .dataGitProcessInterfaceDependencies,
				settings: .dataGitProcessInterfaceSettings,
				coreDataModels: .dataGitProcessInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataGitProcessInterface: TargetReference {
		.data(interface: .gitProcess)
	}
}
