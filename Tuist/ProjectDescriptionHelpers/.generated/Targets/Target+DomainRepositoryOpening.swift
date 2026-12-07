// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryOpeningInterface: Target {
		.domain(
			interface: .repositoryOpening,
			factory: .init(
				destinations: .domainRepositoryOpeningInterfaceDestinations,
				bundlePrefix: .domainRepositoryOpeningInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryOpeningInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryOpeningInterfaceInfoPlist,
				scripts: .domainRepositoryOpeningInterfaceTargetScripts,
				dependencies: .domainRepositoryOpeningInterfaceDependencies,
				settings: .domainRepositoryOpeningInterfaceSettings,
				coreDataModels: .domainRepositoryOpeningInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryOpeningInterface: TargetReference {
		.domain(interface: .repositoryOpening)
	}
}
