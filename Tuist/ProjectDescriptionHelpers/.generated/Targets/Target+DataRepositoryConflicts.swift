// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryConflicts: Target {
		.data(
			implements: .repositoryConflicts,
			factory: .init(
				destinations: .dataRepositoryConflictsDestinations,
				bundlePrefix: .dataRepositoryConflictsBundlePrefix,
				deploymentTargets: .dataRepositoryConflictsDeploymentTargets,
				infoPlist: .dataRepositoryConflictsInfoPlist,
				scripts: .dataRepositoryConflictsTargetScripts,
				dependencies: .dataRepositoryConflictsDependencies,
				settings: .dataRepositoryConflictsSettings,
				coreDataModels: .dataRepositoryConflictsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryConflicts: TargetReference {
		.data(implements: .repositoryConflicts)
	}
}

extension Target {
	public static var dataRepositoryConflictsInterface: Target {
		.data(
			interface: .repositoryConflicts,
			factory: .init(
				destinations: .dataRepositoryConflictsInterfaceDestinations,
				bundlePrefix: .dataRepositoryConflictsInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryConflictsInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryConflictsInterfaceInfoPlist,
				scripts: .dataRepositoryConflictsInterfaceTargetScripts,
				dependencies: .dataRepositoryConflictsInterfaceDependencies,
				settings: .dataRepositoryConflictsInterfaceSettings,
				coreDataModels: .dataRepositoryConflictsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryConflictsInterface: TargetReference {
		.data(interface: .repositoryConflicts)
	}
}
