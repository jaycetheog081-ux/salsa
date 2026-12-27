// Salsa data models, Keychain storage and IPA library.
import Foundation
import SwiftUI
import Security
import RorkSign

enum SalsaKeychain {
    private static let service = "com.c0br4.salsa"

    @discardableResult
    static func set(_ data: Data, account: String) -> Bool {
        delete(account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    static func get(_ account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    static func delete(_ account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func deleteAll(prefix: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let items = result as? [[String: Any]] else { return }
        for item in items {
            if let account = item[kSecAttrAccount as String] as? String, account.hasPrefix(prefix) {
                delete(account)
            }
        }
    }
}

struct SalsaCredential: Codable, Identifiable, Equatable {
    enum Kind: String, Codable {
        case certificate
        case appleID

        var label: String {
            switch self {
            case .certificate: return "Certificate"
            case .appleID: return "Apple ID"
            }
        }
    }

    let id: UUID
    var kind: Kind
    var name: String
    var teamID: String
    var teamName: String?
    var bundlePattern: String?
    var certificateExpiry: Date?
    var profileExpiry: Date?
    var commonName: String?
    var appleID: String?
    var appleIDName: String?
    var createdAt: Date

    var isWildcard: Bool {
        guard let bundlePattern else { return false }
        return bundlePattern.contains("*")
    }

    var subtitle: String {
        if kind == .appleID {
            let team = teamName.map { " · \($0)" } ?? ""
            return "Apple ID account\(team)"
        }
        let pattern = bundlePattern ?? "profile"
        return "Team \(teamID) · App ID \(pattern)"
    }

    func authorizes(bundleID: String) -> Bool {
        guard let pattern = bundlePattern, !pattern.isEmpty else { return true }
        if pattern == "*" { return true }
        if pattern.hasSuffix(".*") {
            return bundleID.hasPrefix(String(pattern.dropLast()))
        }
        return pattern == bundleID
    }

    func isExpired(_ now: Date = Date()) -> Bool {
        if let profileExpiry, profileExpiry <= now { return true }
        if let certificateExpiry, certificateExpiry <= now { return true }
        return false
    }
}

struct SalsaIPA: Codable, Identifiable, Equatable {
    let id: UUID
    var fileName: String
    var storedPath: String
    var appName: String
    var bundleID: String
    var version: String
    var size: Int64
    var iconPath: String?
    var importedAt: Date

    var displaySize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

final class SalsaStore: ObservableObject {
    static let shared = SalsaStore()

    @Published var credentials: [SalsaCredential] = []
    @Published var ipas: [SalsaIPA] = []
    @Published var selectedCredentialID: UUID?

    private let fm = FileManager.default
    private var loading = false

    private init() {
        ensureDirectories()
        loadState()
    }

    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var root: URL { documents.appendingPathComponent("Salsa", isDirectory: true) }
    static var ipasDir: URL { root.appendingPathComponent("IPAs", isDirectory: true) }
    static var iconsDir: URL { root.appendingPathComponent("Icons", isDirectory: true) }
    static var signedDir: URL { root.appendingPathComponent("Signed", isDirectory: true) }

    static var pairingFileURL: URL {
        documents.appendingPathComponent("salsa_pairing.plist")
    }

    private var stateURL: URL { Self.root.appendingPathComponent("state.json") }

    private func ensureDirectories() {
        for dir in [Self.root, Self.ipasDir, Self.iconsDir, Self.signedDir] {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    private struct State: Codable {
        var credentials: [SalsaCredential]
        var ipas: [SalsaIPA]
        var selectedCredentialID: UUID?
    }

    private func loadState() {
        loading = true
        defer { loading = false }
        guard let data = try? Data(contentsOf: stateURL),
              let state = try? JSONDecoder().decode(State.self, from: data) else { return }
        credentials = state.credentials
        ipas = state.ipas
        selectedCredentialID = state.selectedCredentialID
        selectedCredentialID = selectedCredentialID ?? credentials.first?.id
    }

    func save() {
        guard !loading else { return }
        let state = State(credentials: credentials, ipas: ipas, selectedCredentialID: selectedCredentialID)
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: stateURL, options: .atomic)
    }

    // MARK: Credentials

    var selectedCredential: SalsaCredential? {
        guard let selectedCredentialID else { return credentials.first }
        return credentials.first(where: { $0.id == selectedCredentialID }) ?? credentials.first
    }

    func selectCredential(_ id: UUID) {
        selectedCredentialID = id
        save()
    }

    func credential(_ id: UUID?) -> SalsaCredential? {
        guard let id else { return nil }
        return credentials.first(where: { $0.id == id })
    }

    func addCredential(_ credential: SalsaCredential) {
        credentials.removeAll(where: { $0.id == credential.id })
        credentials.insert(credential, at: 0)
        if selectedCredentialID == nil { selectedCredentialID = credential.id }
        save()
    }

    func updateCredential(_ credential: SalsaCredential) {
        if let index = credentials.firstIndex(where: { $0.id == credential.id }) {
            credentials[index] = credential
        } else {
            credentials.insert(credential, at: 0)
        }
        save()
    }

    func removeCredential(_ credential: SalsaCredential) {
        credentials.removeAll(where: { $0.id == credential.id })
        SalsaKeychain.deleteAll(prefix: "cred.\(credential.id.uuidString).")
        if selectedCredentialID == credential.id {
            selectedCredentialID = credentials.first?.id
        }
        save()
    }

    // MARK: IPAs

    func addIPA(_ ipa: SalsaIPA) {
        ipas.removeAll(where: { $0.id == ipa.id || $0.bundleID == ipa.bundleID && $0.version == ipa.version && $0.appName == ipa.appName })
        ipas.insert(ipa, at: 0)
        save()
    }

    func removeIPA(_ ipa: SalsaIPA) {
        ipas.removeAll(where: { $0.id == ipa.id })
        try? fm.removeItem(atPath: ipa.storedPath)
        if let iconPath = ipa.iconPath { try? fm.removeItem(atPath: iconPath) }
        save()
    }

    func ipa(_ id: UUID) -> SalsaIPA? {
        ipas.first(where: { $0.id == id })
    }

    // MARK: IPA import

    /// Copies the IPA into Salsa's storage and extracts name, bundle ID, version and icon.
    func importIPA(from url: URL) async throws -> SalsaIPA {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let id = UUID()
        ensureDirectories()
        let originalName = url.lastPathComponent.isEmpty ? "Imported.ipa" : url.lastPathComponent
        let stored = Self.ipasDir.appendingPathComponent("\(id.uuidString).ipa")
        try fm.copyItem(at: url, to: stored)
        let size = (try? fm.attributesOfItem(atPath: stored.path)[.size] as? NSNumber)?.int64Value ?? 0
        do {
            let ipa = try await Task.detached(priority: .userInitiated) { () -> SalsaIPA in
                let temp = FileManager.default.temporaryDirectory.appendingPathComponent("salsa-ipa-\(id.uuidString)", isDirectory: true)
                defer { try? FileManager.default.removeItem(at: temp) }
                try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
                let metaDir = temp.appendingPathComponent("meta", isDirectory: true)
                let meta = try RorkSigner.extractIPAMetadata(at: stored, outputDirectory: metaDir)
                var iconPath: String? = nil
                if !meta.iconName.isEmpty {
                    let iconURL = metaDir.appendingPathComponent(meta.iconName)
                    let dst = SalsaStore.iconsDir.appendingPathComponent("\(id.uuidString).png")
                    if let data = try? Data(contentsOf: iconURL), !data.isEmpty {
                        try? data.write(to: dst, options: .atomic)
                        iconPath = dst.path
                    }
                }
                return SalsaIPA(
                    id: id, fileName: originalName, storedPath: stored.path,
                    appName: meta.appName.isEmpty ? stored.deletingPathExtension().lastPathComponent : meta.appName,
                    bundleID: meta.appBundleIdentifier,
                    version: meta.appVersion.isEmpty ? "1.0" : meta.appVersion,
                    size: size, iconPath: iconPath, importedAt: Date()
                )
            }.value
            await MainActor.run { self.addIPA(ipa) }
            return ipa
        } catch {
            try? fm.removeItem(at: stored)
            throw error
        }
    }
}
