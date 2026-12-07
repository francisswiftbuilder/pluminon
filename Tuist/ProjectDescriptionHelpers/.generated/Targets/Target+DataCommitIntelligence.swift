// AUTO-GENERATED. DO NOT EDIT.
import ProjectDescription
import TargetPlugin

extension Target {
	public static var dataCommitIntelligence: Target {
		.data(
			implements: .commitIntelligence,
			factory: .init(
				destinations: .dataCommitIntelligenceDestinations,
				bundlePrefix: .dataCommitIntelligenceBundlePrefix,
				deploymentTargets: .dataCommitIntelligenceDeploymentTargets,
				infoPlist: .dataCommitIntelligenceInfoPlist,
				scripts: .dataCommitIntelligenceTargetScripts,
				dependencies: .dataCommitIntelligenceDependencies,
				settings: .dataCommitIntelligenceSettings,
				coreDataModels: .dataCommitIntelligenceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataCommitIntelligence: TargetReference {
		.data(implements: .commitIntelligence)
	}
}

extension Target {
	public static var dataCommitIntelligenceInterface: Target {
		.data(
			interface: .commitIntelligence,
			factory: .init(
				destinations: .dataCommitIntelligenceInterfaceDestinations,
				bundlePrefix: .dataCommitIntelligenceInterfaceBundlePrefix,
				deploymentTargets: .dataCommitIntelligenceInterfaceDeploymentTargets,
				infoPlist: .dataCommitIntelligenceInterfaceInfoPlist,
				scripts: .dataCommitIntelligenceInterfaceTargetScripts,
				dependencies: .dataCommitIntelligenceInterfaceDependencies,
				settings: .dataCommitIntelligenceInterfaceSettings,
				coreDataModels: .dataCommitIntelligenceInterfaceCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataCommitIntelligenceInterface: TargetReference {
		.data(interface: .commitIntelligence)
	}
}

extension Target {
	public static var dataCommitIntelligenceTests: Target {
		.data(
			tests: .commitIntelligence,
			factory: .init(
				destinations: .dataCommitIntelligenceTestsDestinations,
				bundlePrefix: .dataCommitIntelligenceTestsBundlePrefix,
				deploymentTargets: .dataCommitIntelligenceTestsDeploymentTargets,
				infoPlist: .dataCommitIntelligenceTestsInfoPlist,
				scripts: .dataCommitIntelligenceTestsTargetScripts,
				dependencies: .dataCommitIntelligenceTestsDependencies,
				settings: .dataCommitIntelligenceTestsSettings,
				coreDataModels: .dataCommitIntelligenceTestsCoreDataModels
			)
		)
	}
}

extension TargetReference {
	public static var dataCommitIntelligenceTests: TargetReference {
		.data(tests: .commitIntelligence)
	}
}
