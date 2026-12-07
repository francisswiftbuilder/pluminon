// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryStashes: Target {
		.data(
			implements: .repositoryStashes,
			factory: .init(
				destinations: .dataRepositoryStashesDestinations,
				bundlePrefix: .dataRepositoryStashesBundlePrefix,
				deploymentTargets: .dataRepositoryStashesDeploymentTargets,
				infoPlist: .dataRepositoryStashesInfoPlist,
				scripts: .dataRepositoryStashesTargetScripts,
				dependencies: .dataRepositoryStashesDependencies,
				settings: .dataRepositoryStashesSettings,
				coreDataModels: .dataRepositoryStashesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryStashes: TargetReference {
		.data(implements: .repositoryStashes)
	}
}

extension Target {
	public static var dataRepositoryStashesInterface: Target {
		.data(
			interface: .repositoryStashes,
			factory: .init(
				destinations: .dataRepositoryStashesInterfaceDestinations,
				bundlePrefix: .dataRepositoryStashesInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryStashesInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryStashesInterfaceInfoPlist,
				scripts: .dataRepositoryStashesInterfaceTargetScripts,
				dependencies: .dataRepositoryStashesInterfaceDependencies,
				settings: .dataRepositoryStashesInterfaceSettings,
				coreDataModels: .dataRepositoryStashesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryStashesInterface: TargetReference {
		.data(interface: .repositoryStashes)
	}
}
