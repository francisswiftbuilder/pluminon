// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryContent: Target {
		.domain(
			implements: .repositoryContent,
			factory: .init(
				destinations: .domainRepositoryContentDestinations,
				bundlePrefix: .domainRepositoryContentBundlePrefix,
				deploymentTargets: .domainRepositoryContentDeploymentTargets,
				infoPlist: .domainRepositoryContentInfoPlist,
				scripts: .domainRepositoryContentTargetScripts,
				dependencies: .domainRepositoryContentDependencies,
				settings: .domainRepositoryContentSettings,
				coreDataModels: .domainRepositoryContentCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryContent: TargetReference {
		.domain(implements: .repositoryContent)
	}
}

extension Target {
	public static var domainRepositoryContentInterface: Target {
		.domain(
			interface: .repositoryContent,
			factory: .init(
				destinations: .domainRepositoryContentInterfaceDestinations,
				bundlePrefix: .domainRepositoryContentInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryContentInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryContentInterfaceInfoPlist,
				scripts: .domainRepositoryContentInterfaceTargetScripts,
				dependencies: .domainRepositoryContentInterfaceDependencies,
				settings: .domainRepositoryContentInterfaceSettings,
				coreDataModels: .domainRepositoryContentInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryContentInterface: TargetReference {
		.domain(interface: .repositoryContent)
	}
}
