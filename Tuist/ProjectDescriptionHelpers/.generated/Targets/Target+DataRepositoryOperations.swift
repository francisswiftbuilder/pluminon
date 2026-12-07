// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataRepositoryOperations: Target {
		.data(
			implements: .repositoryOperations,
			factory: .init(
				destinations: .dataRepositoryOperationsDestinations,
				bundlePrefix: .dataRepositoryOperationsBundlePrefix,
				deploymentTargets: .dataRepositoryOperationsDeploymentTargets,
				infoPlist: .dataRepositoryOperationsInfoPlist,
				scripts: .dataRepositoryOperationsTargetScripts,
				dependencies: .dataRepositoryOperationsDependencies,
				settings: .dataRepositoryOperationsSettings,
				coreDataModels: .dataRepositoryOperationsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryOperations: TargetReference {
		.data(implements: .repositoryOperations)
	}
}

extension Target {
	public static var dataRepositoryOperationsInterface: Target {
		.data(
			interface: .repositoryOperations,
			factory: .init(
				destinations: .dataRepositoryOperationsInterfaceDestinations,
				bundlePrefix: .dataRepositoryOperationsInterfaceBundlePrefix,
				deploymentTargets: .dataRepositoryOperationsInterfaceDeploymentTargets,
				infoPlist: .dataRepositoryOperationsInterfaceInfoPlist,
				scripts: .dataRepositoryOperationsInterfaceTargetScripts,
				dependencies: .dataRepositoryOperationsInterfaceDependencies,
				settings: .dataRepositoryOperationsInterfaceSettings,
				coreDataModels: .dataRepositoryOperationsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataRepositoryOperationsInterface: TargetReference {
		.data(interface: .repositoryOperations)
	}
}
