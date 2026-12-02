import ComposableArchitecture
import SwiftUI

struct ModelSectionView: View {
	@Bindable var store: StoreOf<SettingsFeature>
	let shouldFlash: Bool

	var body: some View {
		Section("Transcription Model") {
			ModelDownloadView(
				store: store.scope(state: \.modelDownload, action: \.modelDownload),
				shouldFlash: shouldFlash
			)
		}
	}
}
