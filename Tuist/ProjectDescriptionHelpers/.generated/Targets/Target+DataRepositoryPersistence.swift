// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryPersistence: Target {
		.data(
			implements: .repositoryPersistence,
			factory: .init(
				destinations: .dataRepositoryPersistenceDestinations,
				bundlePrefix: .dataRepositoryPersistenceBundlePrefix,
				deploymentTargets: .dataRepositoryPersistenceDeploymentTargets,
				infoPlist: .dataRepositoryPersistenceInfoPlist,
				scripts: .dataRepositoryPersistenceTargetScripts,
				dependencies: .dataRepositoryPersistenceDependencies,
				settings: .dataRepositoryPersistenceSettings,
				coreDataModels: .dataRepositoryPersistenceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryPersistence: TargetReference {
		.data(implements: .repositoryPersistence)
	}
}

extension Target {
	public static var dataRepositoryPersistenceInterface: Target {
		.data(
			interface: .repositoryPersistence,
			factory: .init(
				destinations: .dataRepositoryPersistenceInterfaceDestinations,
				bundlePrefix: .dataRepositoryPersistenceInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryPersistenceInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryPersistenceInterfaceInfoPlist,
				scripts: .dataRepositoryPersistenceInterfaceTargetScripts,
				dependencies: .dataRepositoryPersistenceInterfaceDependencies,
				settings: .dataRepositoryPersistenceInterfaceSettings,
				coreDataModels: .dataRepositoryPersistenceInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryPersistenceInterface: TargetReference {
		.data(interface: .repositoryPersistence)
	}
}

extension Target {
	public static var dataRepositoryPersistenceTests: Target {
		.data(
			tests: .repositoryPersistence,
			factory: .init(
				destinations: .dataRepositoryPersistenceTestsDestinations,
				bundlePrefix: .dataRepositoryPersistenceTestsBundlePrefix,
				deploymentTargets: .dataRepositoryPersistenceTestsDeploymentTargets,
				infoPlist: .dataRepositoryPersistenceTestsInfoPlist,
				scripts: .dataRepositoryPersistenceTestsTargetScripts,
				dependencies: .dataRepositoryPersistenceTestsDependencies,
				settings: .dataRepositoryPersistenceTestsSettings,
				coreDataModels: .dataRepositoryPersistenceTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryPersistenceTests: TargetReference {
		.data(tests: .repositoryPersistence)
	}
}
