# iPhone WebMirror

Mirror your iPhone screen in your browser on a Mac using a USB cable. Use your iPhone as usual while you present an app, walk through a tutorial, or share the browser window in a call. You can play iPhone audio through the Mac’s selected audio output.

**[Download the ZIP](https://github.com/diebraga/iphone-webmirror/archive/refs/heads/main.zip)** · [Quick start](#quick-start) · [Sound](#sound) · [Troubleshooting](#troubleshooting)

<p align="center"><img src="webmirror.png" width="300" alt="WebMirror showing an iPhone lock screen at 09:41"></p>

## Quick start

You’ll need a Mac with Microsoft Edge (or another browser), an iPhone, and a USB cable that supports data transfer. WebMirror runs locally. It doesn’t require QuickTime, a webcam, or an app on your iPhone.

1. **Prepare your Mac.** Open Terminal and run `swiftc --version`. If Swift is missing, run `xcode-select --install` and finish the installation before continuing.
2. **Get the files.** Download and unzip the project. Keep `WebMirror.command`, `Mirror.swift`, and `index.html` in the same folder.
3. **Connect your iPhone.** Plug it into the Mac and unlock it. If prompted, confirm that you trust this Mac on your iPhone.
4. **Launch WebMirror.** In Terminal, type `zsh` followed by a space, drag `WebMirror.command` from Finder into Terminal, then press Return. If Terminal is already in the project folder, run the command below.

```sh
zsh WebMirror.command
```

The launcher compiles the Swift helper on first use and opens a new tab in Microsoft Edge. If Edge isn’t installed, it uses your default browser. Keep Terminal open. Swipe on your iPhone to check that the picture updates. Your Mac displays the screen. Taps, swipes, and typing still happen on the phone.

**To stop mirroring**, press **Control-C** in the Terminal window running WebMirror. If you close the browser tab, the helper pauses the capture after about 8 seconds and iPhone audio plays on the phone again. Reopen the address printed in Terminal to resume.

## Sound

While the WebMirror page is open, iOS sends iPhone audio to the Mac, so the phone stays silent. The browser needs one click before it can play sound: click anywhere on the page, or click the speaker above the mirrored screen (or focus it with **Tab** and press **Space**). When the page is closed, the sound returns to the iPhone.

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

The Swift helper reads the USB screen feed and serves the latest frame to the browser at a random address on `127.0.0.1`. The helper plays audio directly on the Mac. Hosting the HTML on a public website alone can’t provide USB mirroring.

WebMirror keeps the latest frame in memory and doesn’t save a recording. Keep the session URL private. If you share your browser window, viewers can see notifications and anything else that appears on your iPhone.
