// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryRemotes: Target {
		.data(
			implements: .repositoryRemotes,
			factory: .init(
				destinations: .dataRepositoryRemotesDestinations,
				bundlePrefix: .dataRepositoryRemotesBundlePrefix,
				deploymentTargets: .dataRepositoryRemotesDeploymentTargets,
				infoPlist: .dataRepositoryRemotesInfoPlist,
				scripts: .dataRepositoryRemotesTargetScripts,
				dependencies: .dataRepositoryRemotesDependencies,
				settings: .dataRepositoryRemotesSettings,
				coreDataModels: .dataRepositoryRemotesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryRemotes: TargetReference {
		.data(implements: .repositoryRemotes)
	}
}

extension Target {
	public static var dataRepositoryRemotesInterface: Target {
		.data(
			interface: .repositoryRemotes,
			factory: .init(
				destinations: .dataRepositoryRemotesInterfaceDestinations,
				bundlePrefix: .dataRepositoryRemotesInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryRemotesInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryRemotesInterfaceInfoPlist,
				scripts: .dataRepositoryRemotesInterfaceTargetScripts,
				dependencies: .dataRepositoryRemotesInterfaceDependencies,
				settings: .dataRepositoryRemotesInterfaceSettings,
				coreDataModels: .dataRepositoryRemotesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryRemotesInterface: TargetReference {
		.data(interface: .repositoryRemotes)
	}
}
