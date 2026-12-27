import SwiftUI

@main
struct SalsaApp: App {
    @AppStorage("salsa.appearance") private var appearance = "system"

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                SalsaView()
            }
            .tint(Salsa.accent)
            .preferredColorScheme(appearance == "dark" ? .dark : (appearance == "light" ? .light : nil))
        }
    }
}

struct SalsaSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("salsa.appearance") private var appearance = "system"

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Theme")
                } footer: {
                    Text("Salsa uses a warm terracotta and cream theme with native grouped lists, system typography and SF Symbols.")
                }

                Section {
                    HStack(spacing: 12) {
                        Image("SalsaMark")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Salsa").font(.headline)
                            Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                    LabeledContent("Signing", value: "RorkSign · on-device")
                    LabeledContent("Install", value: "Local OTA · itms-services")
                } header: {
                    Text("About")
                } footer: {
                    Text("Salsa signs IPAs with your Apple ID or a certificate in the iOS Keychain and installs them through a local HTTPS manifest. Credentials never leave this device.")
                }
            }
            .listStyle(.insetGrouped)
            .salsaScreenBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
