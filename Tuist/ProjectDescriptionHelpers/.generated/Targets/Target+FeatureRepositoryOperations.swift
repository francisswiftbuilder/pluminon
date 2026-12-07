// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var featureRepositoryOperations: Target {
		.feature(
			implements: .repositoryOperations,
			factory: .init(
				destinations: .featureRepositoryOperationsDestinations,
				bundlePrefix: .featureRepositoryOperationsBundlePrefix,
				deploymentTargets: .featureRepositoryOperationsDeploymentTargets,
				infoPlist: .featureRepositoryOperationsInfoPlist,
				scripts: .featureRepositoryOperationsTargetScripts,
				dependencies: .featureRepositoryOperationsDependencies,
				settings: .featureRepositoryOperationsSettings,
				coreDataModels: .featureRepositoryOperationsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryOperations: TargetReference {
		.feature(implements: .repositoryOperations)
	}
}

extension Target {
	public static var featureRepositoryOperationsInterface: Target {
		.feature(
			interface: .repositoryOperations,
			factory: .init(
				destinations: .featureRepositoryOperationsInterfaceDestinations,
				bundlePrefix: .featureRepositoryOperationsInterfaceBundlePrefix,
				deploymentTargets: .featureRepositoryOperationsInterfaceDeploymentTargets,
				infoPlist: .featureRepositoryOperationsInterfaceInfoPlist,
				scripts: .featureRepositoryOperationsInterfaceTargetScripts,
				dependencies: .featureRepositoryOperationsInterfaceDependencies,
				settings: .featureRepositoryOperationsInterfaceSettings,
				coreDataModels: .featureRepositoryOperationsInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var featureRepositoryOperationsInterface: TargetReference {
		.feature(interface: .repositoryOperations)
	}
}
