// Salsa theme: warm terracotta / salsa red, cream surfaces and charcoal ink.
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import AVFoundation
import Network

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

enum Salsa {
    static let accent = Color(hex: 0xC1121F)
    static let accentDeep = Color(hex: 0x8F1D2C)
    static let red = Color(hex: 0xE63946)
    static let orange = Color(hex: 0xF4A261)
    static let green = Color(hex: 0x2A9D8F)
    static let blue = Color(hex: 0x2F6F8F)
    static let cyan = Color(hex: 0x2A9D8F)
    static let purple = Color(hex: 0x9B5DE5)
    static let gold = Color(hex: 0xE9C46A)
    static let cream = Color(hex: 0xFFF4E6)
    static let charcoal = Color(hex: 0x241B1B)
    static let label = Color(uiColor: .label)
    static let secondaryLabel = Color(uiColor: .secondaryLabel)
}

struct SalsaBackground: View {
    var body: some View {
        Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
    }
}

extension View {
    func salsaScreenBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(SalsaBackground())
    }
}

struct SalsaChip: View {
    let text: String
    var color: Color = Salsa.accent

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.14), in: Capsule())
    }
}

struct SalsaIconTile: View {
    let icon: String
    var tint: Color = Salsa.accent
    var size: CGFloat = 30

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(tint, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
    }
}

// MARK: - Document picker

final class SalsaDocumentPicker: NSObject, UIDocumentPickerDelegate {
    static let shared = SalsaDocumentPicker()
    private var completion: (([URL]) -> Void)?
    private var activePicker: UIDocumentPickerViewController?

    @discardableResult
    func present(contentTypes: [UTType] = [.item, .data],
                 allowsMultiple: Bool = true,
                 completion: @escaping ([URL]) -> Void) -> Bool {
        guard activePicker == nil, let top = Self.topViewController() else { return false }
        self.completion = completion
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = allowsMultiple
        picker.modalPresentationStyle = .formSheet
        activePicker = picker
        top.present(picker, animated: true)
        return true
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let callback = completion
        completion = nil
        activePicker = nil
        callback?(Self.snapshot(urls))
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        completion = nil
        activePicker = nil
    }

    private static func snapshot(_ urls: [URL]) -> [URL] {
        let fm = FileManager.default
        let run = fm.temporaryDirectory
            .appendingPathComponent("SalsaImports", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        do { try fm.createDirectory(at: run, withIntermediateDirectories: true) } catch { return urls }
        var result: [URL] = []
        for (index, url) in urls.enumerated() {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let slot = run.appendingPathComponent("\(index)", isDirectory: true)
            do { try fm.createDirectory(at: slot, withIntermediateDirectories: true) } catch { continue }
            var name = url.lastPathComponent
            if name.isEmpty || name == "/" { name = "import-\(index)" }
            let dest = slot.appendingPathComponent(name)
            do {
                try fm.copyItem(at: url, to: dest)
                result.append(dest)
            } catch {
                if let data = try? Data(contentsOf: url), (try? data.write(to: dest, options: .atomic)) != nil {
                    result.append(dest)
                }
            }
        }
        return result.isEmpty ? urls : result
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        guard let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first else { return nil }
        var top = window.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

// MARK: - Share sheet

final class SalsaSharePresenter {
    static let shared = SalsaSharePresenter()
    private init() {}

    @discardableResult
    func present(fileURL: URL) -> Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        guard let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first else { return false }
        var top = window.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        guard let presenter = top else { return false }
        let activity = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        if let popover = activity.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        presenter.present(activity, animated: true)
        return true
    }
}

// MARK: - Silent audio keepalive while the local install server runs

final class KeepAlive: NSObject {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var audioRunning = false

    func startAudio() {
        guard !audioRunning else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            if player.engine == nil { engine.attach(player) }
            let format = engine.outputNode.inputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else { audioRunning = true; return }
            engine.connect(player, to: engine.mainMixerNode, format: format)
            let frames = max(1024, AVAudioFrameCount(format.sampleRate))
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { audioRunning = true; return }
            buffer.frameLength = frames
            if let channels = buffer.floatChannelData {
                for channel in 0..<Int(format.channelCount) {
                    memset(channels[channel], 0, Int(frames) * MemoryLayout<Float>.size)
                }
            }
            if !engine.isRunning { try engine.start() }
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
            audioRunning = true
        } catch {
            audioRunning = false
        }
    }

    func stopAll() {
        guard audioRunning else { return }
        audioRunning = false
        player.stop()
        if engine.isRunning { engine.stop() }
        if player.engine != nil { engine.detach(player) }
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
