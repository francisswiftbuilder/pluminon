// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryOperations: Target {
		.domain(
			implements: .repositoryOperations,
			factory: .init(
				destinations: .domainRepositoryOperationsDestinations,
				bundlePrefix: .domainRepositoryOperationsBundlePrefix,
				deploymentTargets: .domainRepositoryOperationsDeploymentTargets,
				infoPlist: .domainRepositoryOperationsInfoPlist,
				scripts: .domainRepositoryOperationsTargetScripts,
				dependencies: .domainRepositoryOperationsDependencies,
				settings: .domainRepositoryOperationsSettings,
				coreDataModels: .domainRepositoryOperationsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryOperations: TargetReference {
		.domain(implements: .repositoryOperations)
	}
}

extension Target {
	public static var domainRepositoryOperationsInterface: Target {
		.domain(
			interface: .repositoryOperations,
			factory: .init(
				destinations: .domainRepositoryOperationsInterfaceDestinations,
				bundlePrefix: .domainRepositoryOperationsInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryOperationsInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryOperationsInterfaceInfoPlist,
				scripts: .domainRepositoryOperationsInterfaceTargetScripts,
				dependencies: .domainRepositoryOperationsInterfaceDependencies,
				settings: .domainRepositoryOperationsInterfaceSettings,
				coreDataModels: .domainRepositoryOperationsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryOperationsInterface: TargetReference {
		.domain(interface: .repositoryOperations)
	}
}
