# Skydive Bell

Ring a two-tone bell or speak a typed message on a Mac. The native app and standalone web page both work offline. They use the current audio output and have no server or external packages.

## Use the web page

Open `web/index.html` in Safari or Chrome. Click **Ring bell**, or enter up to 500 characters in **Voice message** and click **Speak**. Click **Stop** to interrupt speech and **Clear** to empty the box. The browser version uses a local English voice, preferring Samantha. The enhanced voice menu is specific to the Mac app.

## Build the Mac app

Use an Apple silicon Mac with macOS 15 or newer and a working Xcode toolchain with the macOS 15 SDK or newer. Run this command from the repository root in Terminal.

```sh
zsh native/build.sh
```

The script renders the bell SVG from the web page, synthesizes the chime, creates the icon, compiles the SwiftUI app, and signs it locally with an ad hoc signature. All generated files go into `build/`. The build does not install the app. Quit an earlier copy before rebuilding or launching a new copy.

## Use the Mac app

1. In Finder, open the repository’s `build` folder and double-click **Skydive Bell**.
2. Click **Ring bell** or press **Command-B** for a chime. The label shows when the bell last rang.
3. Click **Voice message**. Choose **Clear** if the previous text is still there, then type or paste a message.
4. Pick a **Voice** and click **Speak**. The button changes to **Stop** during playback. **Command-Return** also starts or stops speech.
5. To compare voices, wait for **Finished**, choose a different voice, and click **Speak** again. Clear the text when done.

### Local voices

Voice 4 is the default. Voice 2 is another enhanced US English option. The app remembers the selection. Voice availability depends on the Mac.

The app checks for the chosen voice through AVFoundation. If an enhanced voice is unavailable directly, the app runs the bundled `LocalVoice.swift` helper using Swift from `/Applications/Xcode.app`. It passes the message through standard input. The helper uses only voices offered locally and can take a moment to start. If the chosen voice or tool is unavailable, select **Samantha · Standard** for the built-in speech path. The bell works independently.

The app keeps no message history. Anyone looking at the screen can read the text until it is cleared or the app closes. Neither version sends the message to a remote speech service.

## Quick check

Use the phrase “this is a test” to check speech. Listen for the selected voice and look for the completion time. Check **Stop**, **Clear**, and **Ring bell**. If the status changes but audio is silent, check the selected output, headphones, and mute state.
