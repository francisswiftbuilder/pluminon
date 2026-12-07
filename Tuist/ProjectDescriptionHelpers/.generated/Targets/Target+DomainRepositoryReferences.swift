// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryReferences: Target {
		.domain(
			implements: .repositoryReferences,
			factory: .init(
				destinations: .domainRepositoryReferencesDestinations,
				bundlePrefix: .domainRepositoryReferencesBundlePrefix,
				deploymentTargets: .domainRepositoryReferencesDeploymentTargets,
				infoPlist: .domainRepositoryReferencesInfoPlist,
				scripts: .domainRepositoryReferencesTargetScripts,
				dependencies: .domainRepositoryReferencesDependencies,
				settings: .domainRepositoryReferencesSettings,
				coreDataModels: .domainRepositoryReferencesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryReferences: TargetReference {
		.domain(implements: .repositoryReferences)
	}
}

extension Target {
	public static var domainRepositoryReferencesInterface: Target {
		.domain(
			interface: .repositoryReferences,
			factory: .init(
				destinations: .domainRepositoryReferencesInterfaceDestinations,
				bundlePrefix: .domainRepositoryReferencesInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryReferencesInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryReferencesInterfaceInfoPlist,
				scripts: .domainRepositoryReferencesInterfaceTargetScripts,
				dependencies: .domainRepositoryReferencesInterfaceDependencies,
				settings: .domainRepositoryReferencesInterfaceSettings,
				coreDataModels: .domainRepositoryReferencesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryReferencesInterface: TargetReference {
		.domain(interface: .repositoryReferences)
	}
}
