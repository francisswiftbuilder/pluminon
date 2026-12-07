// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryReferences: Target {
		.data(
			implements: .repositoryReferences,
			factory: .init(
				destinations: .dataRepositoryReferencesDestinations,
				bundlePrefix: .dataRepositoryReferencesBundlePrefix,
				deploymentTargets: .dataRepositoryReferencesDeploymentTargets,
				infoPlist: .dataRepositoryReferencesInfoPlist,
				scripts: .dataRepositoryReferencesTargetScripts,
				dependencies: .dataRepositoryReferencesDependencies,
				settings: .dataRepositoryReferencesSettings,
				coreDataModels: .dataRepositoryReferencesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryReferences: TargetReference {
		.data(implements: .repositoryReferences)
	}
}

extension Target {
	public static var dataRepositoryReferencesInterface: Target {
		.data(
			interface: .repositoryReferences,
			factory: .init(
				destinations: .dataRepositoryReferencesInterfaceDestinations,
				bundlePrefix: .dataRepositoryReferencesInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryReferencesInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryReferencesInterfaceInfoPlist,
				scripts: .dataRepositoryReferencesInterfaceTargetScripts,
				dependencies: .dataRepositoryReferencesInterfaceDependencies,
				settings: .dataRepositoryReferencesInterfaceSettings,
				coreDataModels: .dataRepositoryReferencesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryReferencesInterface: TargetReference {
		.data(interface: .repositoryReferences)
	}
}
