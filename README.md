# iPhone WebMirror

Mirror your iPhone screen in Chrome on a Mac using a USB cable. Use your iPhone as usual while you present an app, walk through a tutorial, or share the Chrome window in a call. You can play iPhone audio through the Mac’s selected audio output.

**[Download the ZIP](https://github.com/diebraga/iphone-webmirror/archive/refs/heads/main.zip)** · [Quick start](#quick-start) · [Sound](#sound) · [Troubleshooting](#troubleshooting)

<p align="center"><img src="webmirror.png" width="300" alt="WebMirror showing an iPhone lock screen at 09:41"></p>

## Quick start

You’ll need a Mac with Google Chrome, an iPhone, and a USB cable that supports data transfer. WebMirror runs locally. It doesn’t require QuickTime, a webcam, or an app on your iPhone.

1. **Prepare your Mac.** Open Terminal and run `swiftc --version`. If Swift is missing, run `xcode-select --install` and finish the installation before continuing.
2. **Get the files.** Download and unzip the project. Keep `Demarrer.command`, `Mirror.swift`, and `index.html` in the same folder.
3. **Connect your iPhone.** Plug it into the Mac and unlock it. If prompted, confirm that you trust this Mac on your iPhone.
4. **Launch WebMirror.** In Terminal, type `zsh` followed by a space, drag `Demarrer.command` from Finder into Terminal, then press Return. If Terminal is already in the project folder, run the command below.

```sh
zsh Demarrer.command
```

The launcher compiles the Swift helper on first use and opens a new Chrome tab. Keep Terminal open. Swipe on your iPhone to check that the picture updates. Your Mac displays the screen. Taps, swipes, and typing still happen on the phone.

**To stop mirroring**, press **Control-C** in the Terminal window running WebMirror. Closing the Chrome tab alone leaves the capture process running.

## Sound

Audio starts muted. Click the speaker above the mirrored screen or focus it with **Tab** and press **Space**.

| Speaker icon | Meaning |
| --- | --- |
| Gray with a cross | Muted. Activate it to hear iPhone audio on the Mac. |
| Turquoise with sound waves | Audio enabled. Activate it again to mute. |

The turquoise icon pulses unless reduced motion is enabled. It shows the playback setting, not the volume level. To test audio, play a clip on the iPhone. If you reconnect the cable, check the speaker again.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| Waiting for your iPhone | Unlock the phone and check that it appears in Finder. Complete any trust prompts. If it’s missing, try another data cable or USB port. |
| iPhone connected, waiting for the first frame | Keep the iPhone unlocked, reconnect it, and wait a few seconds. If the screen stays blank, stop the helper and launch it again. |
| No speaker button or an old interface | Stop older WebMirror sessions with Control-C. Run the latest launcher and use the new tab it opens. |
| No USB audio stream available | Start playback on your iPhone, then click the speaker again. Some USB capture sources provide only screen images. |
| Turquoise speaker but no sound | Check the Mac’s output device and volume. The speaker controls playback on the Mac, so sharing a browser tab alone may omit the audio. |
| Connection lost or inactive controls | Run the launcher and use the address printed in Terminal. Opening `index.html` directly or revisiting an old session URL won’t connect to the helper. |

## How it works

The Swift helper reads the USB screen feed and serves the latest frame to Chrome at a random address on `127.0.0.1`. The helper plays audio directly on the Mac. Hosting the HTML on a public website alone can’t provide USB mirroring.

WebMirror keeps the latest frame in memory and doesn’t save a recording. Keep the session URL private. If you share your Chrome window, viewers can see notifications and anything else that appears on your iPhone.
