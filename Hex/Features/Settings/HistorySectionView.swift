import ComposableArchitecture
import SwiftUI
import HexCore

struct HistorySectionView: View {
	@Bindable var store: StoreOf<SettingsFeature>

	var body: some View {
		Section {
			Label {
				Toggle("Save Transcription History", isOn: Binding(
					get: { store.hexSettings.saveTranscriptionHistory },
					set: { store.send(.toggleSaveTranscriptionHistory($0)) }
				))
				Text("Save transcriptions and audio recordings locally")
					.settingsCaption()
			} icon: {
				Image(systemName: "clock.arrow.circlepath")
			}

			if store.hexSettings.saveTranscriptionHistory {
				Label {
					VStack(alignment: .leading, spacing: 6) {
						Text("Dictation Storage Folder")
						Text(store.hexSettings.customStoragePath ?? "Default (App Sandbox)")
							.font(.caption)
							.foregroundColor(.secondary)
							.lineLimit(2)
							.truncationMode(.middle)
						HStack(spacing: 8) {
							Button("Choose Folder…") {
								store.send(.chooseCustomStorageFolder)
							}
							.buttonStyle(.bordered)
							.controlSize(.small)

							Button("Reveal in Finder") {
								store.send(.revealStorageFolder)
							}
							.buttonStyle(.bordered)
							.controlSize(.small)

							if store.hexSettings.customStoragePath != nil {
								Button("Reset") {
									store.send(.clearCustomStorageFolder)
								}
								.buttonStyle(.borderless)
								.controlSize(.small)
								.foregroundStyle(.secondary)
							}
						}
						Text("Saves .wav audio in Recordings/ and standalone .txt + .json transcripts in Transcripts/. Point this to any local directory, encrypted volume, or locally mounted S3 bucket (e.g. mount-s3 or rclone mount).")
							.settingsCaption()
					}
				} icon: {
					Image(systemName: "folder")
				}

				Label {
					HStack {
						Text("Maximum History Entries")
						Spacer()
						Picker("", selection: Binding(
							get: { store.hexSettings.maxHistoryEntries ?? 0 },
							set: { newValue in
								store.send(.setMaxHistoryEntries(newValue == 0 ? nil : newValue))
							}
						)) {
							Text("Unlimited").tag(0)
							Text("50").tag(50)
							Text("100").tag(100)
							Text("200").tag(200)
							Text("500").tag(500)
							Text("1000").tag(1000)
						}
						.pickerStyle(.menu)
						.frame(width: 120)
					}
				} icon: {
					Image(systemName: "number.square")
				}

				if store.hexSettings.maxHistoryEntries != nil {
					Text("Oldest entries will be automatically deleted when limit is reached")
						.settingsCaption()
						.padding(.leading, 28)
				}

				PasteLastTranscriptHotkeyRow(store: store)
			}
		} header: {
			Text("History & Local Storage")
		} footer: {
			if !store.hexSettings.saveTranscriptionHistory {
				Text("When disabled (default), transcriptions are never saved to disk and temporary audio files are deleted immediately after transcription.")
					.font(.footnote)
					.foregroundColor(.secondary)
			}
		}
	}
}

private struct PasteLastTranscriptHotkeyRow: View {
	@Bindable var store: StoreOf<SettingsFeature>

	var body: some View {
		let pasteHotkey = store.hexSettings.pasteLastTranscriptHotkey

		VStack(alignment: .leading, spacing: 12) {
			Label {
				VStack(alignment: .leading, spacing: 2) {
					Text("Paste Last Transcript")
						.font(.subheadline.weight(.semibold))
					Text("Assign a shortcut (modifier + key) to instantly paste your last transcription.")
						.settingsCaption()
				}
			} icon: {
				Image(systemName: "doc.on.clipboard")
			}

			let key = store.isSettingPasteLastTranscriptHotkey ? nil : pasteHotkey?.key
			let modifiers = store.isSettingPasteLastTranscriptHotkey ? store.currentPasteLastModifiers : (pasteHotkey?.modifiers ?? .init(modifiers: []))

			HStack {
				Spacer()
				ZStack {
					HotKeyView(modifiers: modifiers, key: key, isActive: store.isSettingPasteLastTranscriptHotkey)

					if !store.isSettingPasteLastTranscriptHotkey, pasteHotkey == nil {
						Text("Not set")
							.settingsCaption()
					}
				}
				.contentShape(Rectangle())
				.onTapGesture {
					store.send(.startSettingPasteLastTranscriptHotkey)
				}
				Spacer()
			}

			if store.isSettingPasteLastTranscriptHotkey {
				Text("Use at least one modifier (⌘, ⌥, ⇧, ⌃) plus a key.")
					.settingsCaption()
			} else if pasteHotkey != nil {
				Button {
					store.send(.clearPasteLastTranscriptHotkey)
				} label: {
					Label("Clear shortcut", systemImage: "xmark.circle")
				}
				.buttonStyle(.borderless)
				.font(.caption)
				.foregroundStyle(.secondary)
			}
		}
	}
}
