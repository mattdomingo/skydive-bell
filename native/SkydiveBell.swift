import SwiftUI
import AVFoundation

enum Choice: String, CaseIterable {
    case four = "Voice 4 · Enhanced"
    case two = "Voice 2 · Enhanced"
    case standard = "Samantha · Standard"

    var identifier: String {
        switch self {
        case .four: "com.apple.siri.natural.Nora"
        case .two: "com.apple.ttsbundle.gryphon-neural_Simone_en-US_premium"
        case .standard: "com.apple.voice.compact.en-US.Samantha"
        }
    }
}

@MainActor
final class Audio: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    @Published var ringing = false
    @Published var speaking = false
    @Published var bellStatus = "Two-tone chime"
    @Published var voiceStatus = ""
    private var task: Process?
    private var started = false
    private let voice = AVSpeechSynthesisVoice.speechVoices().first {
        $0.name == "Samantha" && $0.language == "en-US"
    } ?? AVSpeechSynthesisVoice(language: "en-US")
    private let synth = AVSpeechSynthesizer()
    private var line: AVSpeechUtterance?
    private var player: AVAudioPlayer?
    private var clock: String { Date().formatted(date: .omitted, time: .standard) }
    var voiceLabel: String { "Ready to speak" }

    override init() {
        super.init()
        synth.delegate = self
        voiceStatus = voiceLabel
    }

    func ring() {
        player?.stop()
        guard let url = Bundle.main.url(forResource: "chime", withExtension: "wav"),
              let next = try? AVAudioPlayer(contentsOf: url) else {
            ringing = false
            bellStatus = "Chime unavailable"
            return
        }
        player = next
        next.delegate = self
        ringing = next.play()
        bellStatus = ringing ? "Ringing…" : "Couldn’t play the bell"
    }

    nonisolated func audioPlayerDidFinishPlaying(_ audio: AVAudioPlayer, successfully ok: Bool) {
        let id = ObjectIdentifier(audio)
        DispatchQueue.main.async { [weak self] in
            guard let self, let current = self.player, id == ObjectIdentifier(current) else { return }
            self.ringing = false
            self.bellStatus = ok ? "Last rang at " + self.clock : "Playback interrupted"
        }
    }

    func toggle(_ text: String, choice: Choice) {
        if speaking {
            stop()
            return
        }
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { voiceStatus = "Type a message first."; return }
        speaking = true
        started = false
        voiceStatus = "Starting voice…"
        if let selected = AVSpeechSynthesisVoice(identifier: choice.identifier)
                ?? (choice == .standard ? voice : nil) {
            let next = AVSpeechUtterance(string: words)
            next.voice = selected
            line = next
            synth.speak(next)
        } else if choice != .standard {
            startLocalVoice(words, choice: choice)
        } else {
            speaking = false
            voiceStatus = "No English voice available"
        }
        let activeTask = task
        let activeLine = line
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self, self.speaking, !self.started,
                  self.task === activeTask, self.line === activeLine else { return }
            self.stop()
            self.voiceStatus = "Voice didn’t start. Try another voice."
        }
    }

    private func stop() {
        line = nil
        let current = task
        task = nil
        if let current, current.isRunning { current.terminate() }
        synth.stopSpeaking(at: .immediate)
        speaking = false
        voiceStatus = "Speech stopped"
    }

    private func startLocalVoice(_ words: String, choice: Choice) {
        let swift = "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift"
        guard FileManager.default.isExecutableFile(atPath: swift),
              let script = Bundle.main.url(forResource:"LocalVoice", withExtension:"swift") else {
            speaking = false
            voiceStatus = "Enhanced voices unavailable. Choose Samantha."
            return
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: swift)
        process.arguments = [script.path, choice.identifier]
        let input = Pipe(), events = Pipe()
        process.standardInput = input
        process.standardOutput = events
        process.standardError = FileHandle.nullDevice
        task = process
        let id = ObjectIdentifier(process)
        process.terminationHandler = { [weak self] finished in
            let ok = finished.terminationStatus == 0
            DispatchQueue.main.async { [weak self] in
                guard let self, let job = self.task, ObjectIdentifier(job) == id else { return }
                self.task = nil
                self.speaking = false
                self.voiceStatus = ok ? "Finished at " + self.clock : "Voice unavailable. Try Samantha."
            }
        }
        do {
            try process.run()
        } catch {
            task = nil
            speaking = false
            voiceStatus = "Enhanced voices unavailable. Choose Samantha."
            return
        }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let sender = input.fileHandleForWriting
            _ = fcntl(sender.fileDescriptor, F_SETNOSIGPIPE, 1)
            try? sender.write(contentsOf: Data(words.utf8))
            try? sender.close()
            guard events.fileHandleForReading.readData(ofLength: 1) == Data([1]) else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, let job = self.task, ObjectIdentifier(job) == id else { return }
                self.started = true
                self.voiceStatus = "Speaking…"
            }
        }
    }

    func shutDown() {
        if speaking { stop() }
        player?.stop()
    }

    nonisolated func speechSynthesizer(_ synth: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, let current = self.line, id == ObjectIdentifier(current) else { return }
            self.started = true
            self.voiceStatus = "Speaking…"
        }
    }

    nonisolated func speechSynthesizer(_ synth: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        complete(utterance, true)
    }

    nonisolated func speechSynthesizer(_ synth: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        complete(utterance, false)
    }

    nonisolated private func complete(_ utterance: AVSpeechUtterance, _ finished: Bool) {
        let id = ObjectIdentifier(utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, let current = self.line, id == ObjectIdentifier(current) else { return }
            self.line = nil
            self.speaking = false
            self.voiceStatus = finished ? "Finished at " + self.clock : "Speech stopped"
        }
    }
}

struct ActionStyle: ButtonStyle {
    var active: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 17, weight: .semibold))
            .frame(maxWidth: .infinity).frame(height: 48)
            .foregroundStyle(.white)
            .background(active ? Color(red:0.51,green:0.31,blue:0.12) : Color(white:0.13),
                        in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}

struct BellView: View {
    @StateObject private var audio = Audio()
    @AppStorage("selectedVoice") private var choice = Choice.four
    @State private var message = ""
    @FocusState private var editing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let title = Font.custom("Georgia", size: 28)

    private var artwork: Image {
        if let url = Bundle.main.url(forResource: "Bell", withExtension: "png"),
           let picture = NSImage(contentsOf: url) {
            return Image(nsImage: picture)
        }
        return Image(systemName: "bell.fill")
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                Text("Attention bell").font(title).frame(height: 36)
                artwork.resizable().scaledToFit().frame(height: 152)
                    .accessibilityHidden(true)
                    .scaleEffect(audio.ringing && !reduceMotion ? 1.06 : 1)
                    .animation(.easeOut(duration:0.15), value:audio.ringing)
                    .padding(.vertical, 17)
                Button { audio.ring() } label: {
                    Label("Ring bell", systemImage: "bell.fill")
                }
                .buttonStyle(ActionStyle(active: audio.ringing))
                .keyboardShortcut("b", modifiers: .command)
                Text(audio.bellStatus).foregroundStyle(.secondary).padding(.top,12)
            }
            .padding(.horizontal,26).padding(.vertical,24)
            .frame(width: 270)
            .background(Color(red:0.984,green:0.945,blue:0.839))
            Divider()
            VStack(spacing: 0) {
                HStack {
                    Text("Voice message").font(title)
                    Spacer()
                    Button("Clear") {
                        message = ""
                        editing = true
                    }
                    .disabled(message.isEmpty)
                }.frame(height: 36)
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $message)
                        .scrollContentBackground(.hidden)
                        .font(.system(size: 17))
                        .padding(.horizontal,9).padding(.vertical,12)
                        .accessibilityLabel("Voice message")
                        .focused($editing)
                        .autocorrectionDisabled()
                    if message.isEmpty {
                        Text("Type a message to speak aloud…")
                            .font(.system(size: 17)).foregroundStyle(Color(white:0.45))
                            .padding(.leading,14).padding(.top,12)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                .frame(height:112)
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(editing ? Color(white:0.34) : Color(white:0.76), lineWidth:editing ? 1.5 : 1))
                .padding(.top,17)
                HStack {
                    Text("Voice").font(.system(size:14, weight:.medium))
                    Spacer()
                    Picker("Voice", selection: $choice) {
                        ForEach(Choice.allCases, id: \.self) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .labelsHidden().accessibilityLabel("Voice")
                    .pickerStyle(.menu).controlSize(.large).frame(width:230)
                    .disabled(audio.speaking)
                }
                .frame(height: 40)
                .padding(.top, 7).padding(.bottom,10)
                Button {
                    if !audio.speaking { editing = true }
                    audio.toggle(message, choice: choice)
                } label: {
                    Label(audio.speaking ? "Stop" : "Speak", systemImage: audio.speaking ? "stop.fill" : "speaker.wave.2.fill")
                }
                .buttonStyle(ActionStyle(active: audio.speaking))
                .keyboardShortcut(.return, modifiers: .command)
                Text(audio.voiceStatus).foregroundStyle(.secondary).padding(.top,12)
            }
            .padding(.horizontal,26).padding(.vertical,24)
            .frame(width:416)
            .background(Color.white)
        }
        .fixedSize()
        .preferredColorScheme(.light)
        .onAppear { editing = true }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in audio.shutDown() }
        .onDisappear { audio.shutDown() }
        .onChange(of: choice) { _, _ in
            audio.voiceStatus = audio.voiceLabel
            editing = true
        }
        .onChange(of: message) { _, _ in
            if !audio.speaking { audio.voiceStatus = audio.voiceLabel }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct SkydiveBell: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Window("Skydive Bell", id: "bell") { BellView() }
            .windowResizability(.contentSize)
            .restorationBehavior(.disabled)
    }
}
