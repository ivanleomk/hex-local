import ComposableArchitecture
import SwiftUI

struct AboutView: View {
    @Bindable var store: StoreOf<SettingsFeature>
    @State private var showingChangelog = false

    var body: some View {
        Form {
            Section {
                HStack {
                    Label("Version", systemImage: "info.circle")
                    Spacer()
                    Text("\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown") (Hardened Local)")
                }
                HStack {
                    Label("Privacy", systemImage: "lock.shield")
                    Spacer()
                    Text("Zero telemetry · Auto-updater removed")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Label("Changelog", systemImage: "doc.text")
                    Spacer()
                    Button("Show Changelog") {
                        showingChangelog.toggle()
                    }
                    .buttonStyle(.bordered)
                    .sheet(isPresented: $showingChangelog, onDismiss: {
                        showingChangelog = false
                    }) {
                        ChangelogView()
                    }
                }
                HStack {
                    Label("Source Code", systemImage: "apple.terminal.on.rectangle")
                    Spacer()
                    Link("GitHub (hex-local)", destination: URL(string: "https://github.com/ivanleomk/hex-local")!)
                }
            }
        }
        .formStyle(.grouped)
    }
}
