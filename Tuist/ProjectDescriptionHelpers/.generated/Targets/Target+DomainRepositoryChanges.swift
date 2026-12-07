// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryChanges: Target {
		.domain(
			implements: .repositoryChanges,
			factory: .init(
				destinations: .domainRepositoryChangesDestinations,
				bundlePrefix: .domainRepositoryChangesBundlePrefix,
				deploymentTargets: .domainRepositoryChangesDeploymentTargets,
				infoPlist: .domainRepositoryChangesInfoPlist,
				scripts: .domainRepositoryChangesTargetScripts,
				dependencies: .domainRepositoryChangesDependencies,
				settings: .domainRepositoryChangesSettings,
				coreDataModels: .domainRepositoryChangesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryChanges: TargetReference {
		.domain(implements: .repositoryChanges)
	}
}

extension Target {
	public static var domainRepositoryChangesInterface: Target {
		.domain(
			interface: .repositoryChanges,
			factory: .init(
				destinations: .domainRepositoryChangesInterfaceDestinations,
				bundlePrefix: .domainRepositoryChangesInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryChangesInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryChangesInterfaceInfoPlist,
				scripts: .domainRepositoryChangesInterfaceTargetScripts,
				dependencies: .domainRepositoryChangesInterfaceDependencies,
				settings: .domainRepositoryChangesInterfaceSettings,
				coreDataModels: .domainRepositoryChangesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryChangesInterface: TargetReference {
		.domain(interface: .repositoryChanges)
	}
}
