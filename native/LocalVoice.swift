// Executed by the local Xcode Swift tool. Only a voice ID is passed as an
// argument. Message text arrives as data on stdin, never as Swift source.
import AVFoundation
import Foundation

final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synth: AVSpeechSynthesizer, didStart line: AVSpeechUtterance) {
        FileHandle.standardOutput.write(Data([1]))
    }
    func speechSynthesizer(_ synth: AVSpeechSynthesizer, didFinish line: AVSpeechUtterance) {
        exit(0)
    }
    func speechSynthesizer(_ synth: AVSpeechSynthesizer, didCancel line: AVSpeechUtterance) {
        exit(3)
    }
}

let data = FileHandle.standardInput.readDataToEndOfFile()
guard CommandLine.arguments.count == 2,
      let words = String(data: data, encoding: .utf8), !words.isEmpty,
      let voice = AVSpeechSynthesisVoice.speechVoices().first(where: {
          $0.identifier == CommandLine.arguments[1] && $0.quality == .enhanced
      }) else { exit(2) }
let speaker = Speaker()
let synth = AVSpeechSynthesizer()
let line = AVSpeechUtterance(string: words)
line.voice = voice
synth.delegate = speaker
synth.speak(line)
RunLoop.main.run()
