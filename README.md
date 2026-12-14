# iPhone WebMirror

View an iPhone screen in Chrome on a Mac over USB. Use the speaker button to enable or mute iPhone audio. No QuickTime window or webcam is required.

<p align="center"><img src="webmirror.png" width="320" alt="iPhone lock screen mirrored at 09:41 in WebMirror"></p>
 
## Run locally

1. Install Google Chrome and the Xcode Command Line Tools on macOS.
2. Download and extract this repository. Open Terminal in the extracted folder.
3. Connect and unlock your iPhone. Trust the Mac if prompted.
4. Run `zsh Demarrer.command`. The launcher compiles the Swift helper and opens Chrome.

The helper serves frames on the Mac at a randomized loopback address. Keep the address private. Press Control-C in the launcher terminal to stop the helper and screen capture. Closing the tab alone does not stop the helper.

Device detection and audio availability depend on macOS and the USB capture source.
