import SwiftUI

extension EnvironmentValues {
	@Entry var pluminonSettingsTab: Binding<PluminonSettingsTab>?
}

enum PluminonSettingsTab: Hashable {
	case general
	case accounts
}
