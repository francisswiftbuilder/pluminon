// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryRemotes: Target {
		.domain(
			implements: .repositoryRemotes,
			factory: .init(
				destinations: .domainRepositoryRemotesDestinations,
				bundlePrefix: .domainRepositoryRemotesBundlePrefix,
				deploymentTargets: .domainRepositoryRemotesDeploymentTargets,
				infoPlist: .domainRepositoryRemotesInfoPlist,
				scripts: .domainRepositoryRemotesTargetScripts,
				dependencies: .domainRepositoryRemotesDependencies,
				settings: .domainRepositoryRemotesSettings,
				coreDataModels: .domainRepositoryRemotesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryRemotes: TargetReference {
		.domain(implements: .repositoryRemotes)
	}
}

extension Target {
	public static var domainRepositoryRemotesInterface: Target {
		.domain(
			interface: .repositoryRemotes,
			factory: .init(
				destinations: .domainRepositoryRemotesInterfaceDestinations,
				bundlePrefix: .domainRepositoryRemotesInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryRemotesInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryRemotesInterfaceInfoPlist,
				scripts: .domainRepositoryRemotesInterfaceTargetScripts,
				dependencies: .domainRepositoryRemotesInterfaceDependencies,
				settings: .domainRepositoryRemotesInterfaceSettings,
				coreDataModels: .domainRepositoryRemotesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryRemotesInterface: TargetReference {
		.domain(interface: .repositoryRemotes)
	}
}
