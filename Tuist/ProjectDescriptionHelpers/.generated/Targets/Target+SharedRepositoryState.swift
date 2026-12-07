// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var sharedRepositoryStateInterface: Target {
		.shared(
			interface: .repositoryState,
			factory: .init(
				destinations: .sharedRepositoryStateInterfaceDestinations,
				bundlePrefix: .sharedRepositoryStateInterfaceBundlePrefix,
				deploymentTargets: .sharedRepositoryStateInterfaceDeploymentTargets,
				infoPlist: .sharedRepositoryStateInterfaceInfoPlist,
				scripts: .sharedRepositoryStateInterfaceTargetScripts,
				dependencies: .sharedRepositoryStateInterfaceDependencies,
				settings: .sharedRepositoryStateInterfaceSettings,
				coreDataModels: .sharedRepositoryStateInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var sharedRepositoryStateInterface: TargetReference {
		.shared(interface: .repositoryState)
	}
}
