# Skydive Bell

Ring a two-tone bell or read a typed message aloud on a Mac. Both versions use the current audio output and work offline with locally available voices. No server, account, or third-party packages are required.

## Use the web page

Open `web/index.html` in Safari or Chrome. Click **Ring bell**, or enter up to 500 characters in **Voice message** and click **Speak**. **Stop** interrupts speech and **Clear** empties the box.

The page uses Web Audio and the browser's speech engine. It only selects English voices the browser reports as local, preferring Samantha. If none are available, the bell still works. The enhanced voice menu is specific to the Mac app.

## Build the Mac app

Use an Apple silicon Mac running macOS 15 or later with a working Xcode toolchain and the macOS 15 SDK or newer. The build targets arm64 only. Testing used macOS 27.2.1 and Xcode 27.2. Earlier supported targets have not been tested.

Quit any previous build. From the repository root in Terminal, run

```sh
zsh native/build.sh
```

The script renders the artwork, generates the chime, compiles the app, and signs it locally with an ad hoc signature. It uses a temporary directory for signing to avoid Finder metadata in synced folders. It verifies a fresh copy before replacing `build/Skydive Bell.app`. Keep personal files outside that generated app. Rebuilding replaces its contents, including any files added by hand.

The build does not install or launch the app. For local use, open the `build` folder in Finder and double-click **Skydive Bell**. The build is not Developer ID signed or notarized for distribution.

## Use the Mac app

1. Click **Ring bell** or press **Command-B**. The label shows when the bell last rang.
2. Click **Voice message**. Choose **Clear** if the previous text is still there, then type or paste a message.
3. Choose a **Voice** and click **Speak**. The button changes to **Stop** during playback. **Command-Return** also starts or stops speech.
4. To compare voices, wait for **Finished**, choose another voice, and click **Speak** again. Clear the text when done.

### Voice availability and fallback

The menu lists three fixed choices. It remembers the last selection and does not check availability until playback.

- **Voice 4 · Enhanced** is the initial choice. **Voice 2 · Enhanced** is another US English option. Both are best effort. The app first asks AVFoundation for the selected identifier. If unavailable, it runs the bundled `LocalVoice.swift` helper using the Swift interpreter at `/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift`. The helper looks for the exact enhanced voice on the Mac.
- **On the tested Mac, both enhanced voices required full Xcode at that location during playback.** Command Line Tools alone or Xcode at another path will not satisfy the helper. Even with Xcode, the installed voices and what the interpreter can access may vary. Startup can take a moment. The app cancels a request that has not started after ten seconds.
- **If speech fails, select Samantha · Standard and click Speak again.** Switching from enhanced to standard is manual. This path runs in the app without Xcode. It prefers Samantha and can use the system's US English voice if Samantha is missing. The bell works independently.

Apple has [documented limits on Siri voices in AVSpeechSynthesizer](https://developer.apple.com/videos/play/wwdc2020/10022/?time=206). The helper's observed behavior is not a guarantee for other Macs or future releases.

### Privacy and assets

The app saves the voice choice, with no message history. The helper receives text on standard input. Neither version includes a remote speech service, analytics, or recording functionality. Text is visible until cleared or closed, and nearby listeners may hear it.

The web page contains the inline SVG artwork and generates its chime with oscillators. `native/Assets.swift` derives the app icon and bell image from the page's bell SVG and synthesizes a WAV from the same tones. Keep the SVG opening tag in sync with the extractor if editing the artwork.

The app uses SwiftUI, AppKit, AVFoundation, and system fonts and symbols. No Apple voice models, speech recordings, fonts, or symbol files are included. Apple's [macOS software license](https://www.apple.com/legal/sla/) and [Xcode and SDK terms](https://www.apple.com/legal/sla/docs/xcode.pdf) govern those components separately. Check the applicable voice terms before recording, sharing, or using speech commercially.

## Quick check

Run the build command twice. Open the app and speak “this is a test” with each available voice. Verify that **Stop** interrupts playback, **Clear** resets the text, and **Ring bell** plays two tones and updates the timestamp. If an enhanced voice fails, try Samantha. If all audio is silent, check the current output device, headphones, and mute state.

## License

Skydive Bell is licensed under the [MIT License](LICENSE).
