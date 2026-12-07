// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var domainRepositoryStashes: Target {
		.domain(
			implements: .repositoryStashes,
			factory: .init(
				destinations: .domainRepositoryStashesDestinations,
				bundlePrefix: .domainRepositoryStashesBundlePrefix,
				deploymentTargets: .domainRepositoryStashesDeploymentTargets,
				infoPlist: .domainRepositoryStashesInfoPlist,
				scripts: .domainRepositoryStashesTargetScripts,
				dependencies: .domainRepositoryStashesDependencies,
				settings: .domainRepositoryStashesSettings,
				coreDataModels: .domainRepositoryStashesCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryStashes: TargetReference {
		.domain(implements: .repositoryStashes)
	}
}

extension Target {
	public static var domainRepositoryStashesInterface: Target {
		.domain(
			interface: .repositoryStashes,
			factory: .init(
				destinations: .domainRepositoryStashesInterfaceDestinations,
				bundlePrefix: .domainRepositoryStashesInterfaceBundlePrefix,
				deploymentTargets: .domainRepositoryStashesInterfaceDeploymentTargets,
				infoPlist: .domainRepositoryStashesInterfaceInfoPlist,
				scripts: .domainRepositoryStashesInterfaceTargetScripts,
				dependencies: .domainRepositoryStashesInterfaceDependencies,
				settings: .domainRepositoryStashesInterfaceSettings,
				coreDataModels: .domainRepositoryStashesInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var domainRepositoryStashesInterface: TargetReference {
		.domain(interface: .repositoryStashes)
	}
}
