// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositorySync: Target {
		.domain(
			implements: .repositorySync,
			factory: .init(
				destinations: .domainRepositorySyncDestinations,
				bundlePrefix: .domainRepositorySyncBundlePrefix,
				deploymentTargets: .domainRepositorySyncDeploymentTargets,
				infoPlist: .domainRepositorySyncInfoPlist,
				scripts: .domainRepositorySyncTargetScripts,
				dependencies: .domainRepositorySyncDependencies,
				settings: .domainRepositorySyncSettings,
				coreDataModels: .domainRepositorySyncCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositorySync: TargetReference {
		.domain(implements: .repositorySync)
	}
}

extension Target {
	public static var domainRepositorySyncInterface: Target {
		.domain(
			interface: .repositorySync,
			factory: .init(
				destinations: .domainRepositorySyncInterfaceDestinations,
				bundlePrefix: .domainRepositorySyncInterfaceBundlePrefix,
				deploymentTargets: .domainRepositorySyncInterfaceDeploymentTargets,
				infoPlist: .domainRepositorySyncInterfaceInfoPlist,
				scripts: .domainRepositorySyncInterfaceTargetScripts,
				dependencies: .domainRepositorySyncInterfaceDependencies,
				settings: .domainRepositorySyncInterfaceSettings,
				coreDataModels: .domainRepositorySyncInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositorySyncInterface: TargetReference {
		.domain(interface: .repositorySync)
	}
}
