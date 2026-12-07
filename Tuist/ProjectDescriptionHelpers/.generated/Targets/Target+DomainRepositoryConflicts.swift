// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryConflicts: Target {
		.domain(
			implements: .repositoryConflicts,
			factory: .init(
				destinations: .domainRepositoryConflictsDestinations,
				bundlePrefix: .domainRepositoryConflictsBundlePrefix,
				deploymentTargets: .domainRepositoryConflictsDeploymentTargets,
				infoPlist: .domainRepositoryConflictsInfoPlist,
				scripts: .domainRepositoryConflictsTargetScripts,
				dependencies: .domainRepositoryConflictsDependencies,
				settings: .domainRepositoryConflictsSettings,
				coreDataModels: .domainRepositoryConflictsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryConflicts: TargetReference {
		.domain(implements: .repositoryConflicts)
	}
}

extension Target {
	public static var domainRepositoryConflictsInterface: Target {
		.domain(
			interface: .repositoryConflicts,
			factory: .init(
				destinations: .domainRepositoryConflictsInterfaceDestinations,
				bundlePrefix: .domainRepositoryConflictsInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryConflictsInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryConflictsInterfaceInfoPlist,
				scripts: .domainRepositoryConflictsInterfaceTargetScripts,
				dependencies: .domainRepositoryConflictsInterfaceDependencies,
				settings: .domainRepositoryConflictsInterfaceSettings,
				coreDataModels: .domainRepositoryConflictsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryConflictsInterface: TargetReference {
		.domain(interface: .repositoryConflicts)
	}
}
