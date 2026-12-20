<div align="center">

<img src="docs/artwork/powerplay-banner.svg" alt="PowerPlay blue-purple equilateral play-button artwork" width="640" />

# PowerPlay

**Plex on Fire TV, built around the remote — with smart shuffle, room-to-room playback, audio calibration, and Home Assistant control.**

[![Latest release](https://img.shields.io/badge/Download-Latest%20APK-7C3AED?style=for-the-badge&logo=github&logoColor=white)](https://github.com/The-Power-0/PowerPlay/releases/latest)
[![PowerShuffle](https://img.shields.io/badge/Feature-PowerShuffle-6D28D9?style=for-the-badge)](#powershuffle)
[![Fire OS](https://img.shields.io/badge/Fire%20OS-7%20%2F%208-30303B?style=for-the-badge)](#compatibility)
[![GPLv3](https://img.shields.io/badge/License-GPLv3-5930A5?style=for-the-badge)](LICENSE)

*An independently maintained, GPL-3.0-licensed fork of [Plezy](https://github.com/edde746/plezy). Not affiliated with Plex, Plezy, or Amazon.*

[Download](#download) · [Features](#features) · [PowerShuffle](#powershuffle) · [PowerLink](#powerlink--room-to-room-playback) · [Audio & sync](#audio--av-synchronization) · [Setup & compatibility](#compatibility)

</div>

---

## Start here

PowerPlay is the **Fire TV Plex player**. [PowerLink](https://github.com/The-Power-0/PowerLink) is its optional **Home Assistant companion** for PowerShuffle and room-to-room playback.

| What you want to do | Where to start |
| --- | --- |
| Watch Plex on a Fire TV | [Download the latest APK](#download) and sideload it. |
| Shuffle a show's episodes intelligently | [PowerShuffle](#powershuffle) + the PowerLink integration. |
| Move a playing queue to another room | [PowerLink handoffs](#powerlink--room-to-room-playback). |
| Trigger playback from Home Assistant | [Automation reference](#home-assistant--automations). |
| Fix lip sync or use a legacy surround receiver | [Audio and A/V synchronization](#audio--av-synchronization). |

## Download

**[Get the latest stable PowerPlay APK](https://github.com/The-Power-0/PowerPlay/releases/latest)** — open **Assets** and choose the `PowerPlay-vX.Y.Z.apk` for your Fire TV.

<details>
<summary><strong>Installation commands, updates and release details</strong></summary>

### [Get the latest stable PowerPlay release](https://github.com/The-Power-0/PowerPlay/releases/latest)

The link always points to the **current stable release**. Under **Assets**, download the `PowerPlay-vX.Y.Z.apk` file for Fire TV. The same release includes version-matched source archives and SHA-256 checksums.

**Install:** Sideload the APK using ADB or another Fire TV sideloading tool. With Android platform tools installed:

~~~bash
adb install -r PowerPlay-vX.Y.Z.apk
~~~

A matching signing certificate permits an update in place. If Android reports `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, the existing app was signed with a different key. Reinstallation may require uninstalling the previous package, **which deletes its local app data**; back up what you need first.

**PowerPlay 2.3.1:** The Christmas mark follows the active theme throughout sign-in, startup, About and theme settings. Opt in to **Seasonal home screen icon (Experimental)** under Settings → Appearance → Theme to switch the Fire TV launcher artwork after fully exiting. The experiment is off by default; Fire TV may cache artwork or require re-pinning favourites. Older Fire OS versions can briefly show the standard system-owned splash.

**PowerPlay 2.3.0:** Christmas colors are available year-round and automatically activate in December when seasonal colors are enabled. Your regular color returns in January; Light, Dark, System and true-black OLED remain independent. Manage automatic colors in Settings → Appearance → Theme.

**PowerPlay 2.2.1:** A redesigned offline A/V calibration test uses a continuous timing ruler, a sustained tone and A/B comparison. It builds on the playback, HDR, refresh-rate and navigation improvements in 2.2.0. Existing PowerLink pairing, queue compatibility, PowerShuffle history and previously saved audio offsets are preserved.

</details>

## Features

| | |
| --- | --- |
| **Plex-first playback** | Movies and TV shows with Fire TV-focused navigation and ExoPlayer / Media3 playback. |
| **PowerShuffle** | Per-show intelligent randomization with completion history, two skip choices, and automatic cycle rollover. |
| **PowerLink** | Transfer the active episode, position and queue between paired Fire Sticks, with compatible HD/4K matching. |
| **Audio calibration** | Continuous 60 fps timing ruler, sustained tone, live ±10/50 ms adjustment and saved-versus-tuned A/B comparison. Separate standard PCM and Pro Logic device offsets. |
| **Legacy surround** | Experimental opt-in Pro Logic I-compatible stereo Lt/Rt matrix for decodable multichannel PCM, with speaker tests and performance diagnostics. |
| **Fire TV performance** | Tuning for startup, artwork loading, network activity, memory use and D-pad responsiveness. |
| **Hardware-aware libraries** | Recognized 1080p-only devices hide libraries ending in `[4K]` by default; 4K-capable devices keep them visible even in a 1080p HDMI mode. |
| **Eleven themes** | Curated palettes including Christmas, Aurora and Synthwave; Light, Dark, System and OLED appearance modes; optional automatic seasonal colors. |
| **Home Assistant ready** | Deep links, room-specific launch actions, and an optional HACS integration that owns PowerLink/PowerShuffle state. |

The `[4K]` library behavior is a **user-adjustable default**, not an access restriction. Manual library visibility choices are preserved.

## PowerShuffle

**Shuffle one show without losing track of what you've already seen through PowerShuffle.**

On a TV show's detail page, choose **PowerShuffle** instead of ordinary Shuffle. Home Assistant keeps an independent, per-Plex-profile episode history and builds a randomized rotation from eligible episodes. Normal Plex watched status, ordinary playback, and the existing Shuffle action do **not** change PowerShuffle history.

<details>
<summary><strong>Skip choices, rotation rules and getting started</strong></summary>

### Two deliberate skip choices

| Action | What happens |
| --- | --- |
| **Skip for 5 days** | The episode stays out of PowerShuffle for **120 elapsed hours**, including across a cycle change. |
| **Skip until next cycle** | The episode is deferred for the rest of the current rotation; it returns when the next rotation begins. |

Press **Next** during an unfinished PowerShuffle episode to choose. The Fire TV dialog has two selectable options, D-pad navigation, and **Back to cancel**. Normal pause, exit, shutdown, or handoff does not count as a skip.

### How a rotation works

1. PowerShuffle randomizes episodes that haven't been completed in the current rotation and aren't excluded by a skip.
2. Completion is based on **unique viewed content** (90% by default), not simply seeking to the end. Verified automatic intro/credits skips are taken into account.
3. Incomplete episodes remain available and restart from the beginning if chosen again. An active PowerLink handoff preserves the in-progress playhead instead.
4. When the rotation is fully completed, the next one begins. If every remaining episode has been deferred **until next cycle**, PowerShuffle records a **partial rotation** and advances without treating those episodes as watched.
5. Recently completed episodes get soft repeat protection (seven days by default). A five-day skip remains a hard exclusion; if none are eligible, playback waits rather than ignoring that skip.

**Recent queues resume:** PowerShuffle keeps the same randomized order during a recent session. After 12 hours of inactivity by default, it builds a new order from the currently eligible pool **without resetting watched progress or skips**. Home Assistant retains the complete logical rotation; the Fire Stick uses a small rolling window.

### Getting started

PowerShuffle requires **PowerPlay 1.4.0+** and the **[PowerLink HACS integration 0.3.0+](https://github.com/The-Power-0/PowerLink)** on a reachable Home Assistant instance.

1. Install and configure PowerLink in Home Assistant, then register and pair your Fire Stick in **PowerPlay → Settings → PowerLink**.
2. Open a Plex TV show and select **PowerShuffle**.
3. Use Home Assistant's **PowerLink → Configure → Manage PowerShuffle shows** to view tracked shows, reset a cycle or clear five-day skips. **PowerShuffle global settings** controls the completion threshold, queue inactivity, recent-repeat protection, queue window and specials.

Every Plex profile has its own progress. Starting the **same active show's** PowerShuffle on another paired Fire Stick can automatically request a PowerLink transfer.

</details>

## PowerLink — room-to-room playback

<div align="center">

**Play in one room. Continue in another.**

[![PowerLink HACS](https://img.shields.io/badge/Companion-PowerLink%20HACS-7C3AED?style=flat-square)](https://github.com/The-Power-0/PowerLink)
[![PowerLink 0.3.0+](https://img.shields.io/badge/Compatible-PowerLink%200.3.0%2B-373047?style=flat-square)](https://github.com/The-Power-0/PowerLink/releases/latest)

</div>

PowerLink uses Home Assistant to discover **already-integrated** Fire Sticks, handle power-on routines, prepare the correct Plex media versions and transfer an ordered queue. From the player, select the **PowerLink** icon and choose a registered destination. The source is paused **only after** the destination confirms playback started.

<details>
<summary><strong>Transfer guarantees, quality matching and device pairing</strong></summary>

- Preserves shuffled or sequential queue order and the current playback position.
- Supports HD/4K alternatives when matching versions of the same media can be verified.
- Uses scoped, per-device pairing credentials rather than a Home Assistant administrator token in the app.
- Supports custom Home Assistant wake routines and eligible routed networks; it does **not** automatically create a tunnel or discover unknown LAN devices.

PowerShuffle sessions also travel through PowerLink, preserving their cycle and completion history. See the [PowerLink setup guide](https://github.com/The-Power-0/PowerLink#installation) for installation, device registration and pairing.

</details>

## Audio & A/V synchronization

### Calibrate lip sync with the timing ruler (2.2.1+)

Use **Settings → Video Playback → Audio diagnostics → Audio/video synchronization test**. No internet connection, Plex server, microphone, or Home Assistant is required.

A continuous gold marker moves across a scale marked in 100 ms intervals. The audio tone **starts at 0 ms and lasts 300 ms**; its end aligns with the right edge of the green area. You can follow the marker before, during and after the tone instead of trying to catch a momentary flash.

| What you hear | What to do |
| --- | --- |
| The tone starts before the marker crosses zero | Select **Later +50** or **Later +10** to delay the audio. |
| The tone starts after the marker crosses zero | Select **Earlier −50** or **Earlier −10** to advance the audio. |
| The tone starts at zero and ends at the green area's right edge | Use **Compare saved** to A/B check your improvement; return to tuned, then **Save calibration**. |

1. Turn on the television, soundbar or receiver and select the sound/output mode you actually use. Keep the volume comfortable.
2. Start with coarse 50 ms corrections, then refine with 10 ms steps. Watch at least two full sweeps after each change to allow playback to settle. For example, if the tone starts around +100 ms on the ruler, try **Earlier −50** twice.
3. Compare the current tuning to the original saved offset without losing your work. **Reset to 0** previews zero; **Back** leaves the saved setting unchanged.
4. Save when both ends of the tone line up as closely as you can perceive. Repeat on each Fire TV and for each audio mode that you use.

Standard PCM and Pro Logic have separate device-local corrections (−1000 to +1000 ms). Toggle the Pro Logic playback setting before opening the calibration screen to tune the other mode. Per-title corrections remain separate and are added to the active device offset; reset old per-title corrections if they compensate for the same device latency.

The 60 fps H.264 / 5.1 AAC sample plays through PowerPlay's real Media3 audio/video pipeline, including matrix processing when enabled. The marker is encoded with the tone rather than animated with a separate UI timer. No microphone or automatic measurement is used: the 10 ms adjustment step is not a claim of 10 ms perceptual or hardware accuracy. Other codecs, passthrough, HDR/refresh-rate modes and changes to the HDMI or sound system may introduce different latency. Verify with real dialogue after calibrating.

### Pro Logic I-compatible matrix surround (experimental)

For legacy receivers that decode original Dolby Pro Logic, enable **Settings → Video Playback → Audio → Pro Logic I matrix surround (experimental)**. Disabled by default, it converts supported decoded multichannel PCM into a stereo Lt/Rt signal in real time. Ordinary stereo and already matrix-encoded stereo are left unchanged. It works with supported decoder formats such as AC3/E-AC3, DTS/DTS-HD, TrueHD, AAC and others when a usable PCM layout is available; a bundled FFmpeg audio decoder may be used if the hardware decoder collapses channels.

- Use stereo PCM output on the Fire TV and display, and select the receiver's Pro Logic decoding mode. An optical PCM stereo DAC may be useful for an analog receiver.
- In **Audio diagnostics → Test Pro Logic speaker output**, verify front left, center, front right and shared mono rear steering at modest volume. The test works even if the playback preference is off.
- The player's performance overlay reports actual PCM input/output channel counts, matrix activity, processed buffers, audio underruns and processing cost. “Active – Lt/Rt” confirms in-app encoding, not downstream speaker steering.

This is an independent, experimental implementation, not Dolby-certified. Original Pro Logic reconstructs a shared mono surround, not discrete 5.1/7.1, LFE or object-based Atmos/DTS:X. Unusual source layouts and decoder/output compatibility can vary. When the source is stereo, the existing signal is preserved. See [2.1.3 release details](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.1.3) for decoder and layout limits.

## Home Assistant & automations

PowerPlay responds to Android VIEW intents using its own URI scheme. A controller can target the Fire Stick that should receive a normal Plex playback request.

<details>
<summary><strong>Deep links, example actions and limitations</strong></summary>

| Action | Example |
| --- | --- |
| **Shuffle one Plex show** | `powerplay://shuffle?server=SERVER_ID&show=SHOW_RATING_KEY` |
| **Open a Plex item in shuffle mode** | `powerplay://play?server=SERVER_ID&id=SHOW_RATING_KEY&mode=shuffle` |
| **Open PowerPlay on a registered TV** | `powerlink.open_device` in Home Assistant |
| **Transfer current playback** | In-player PowerLink control or `powerlink.capture_handoff` |

`SERVER_ID` and `SHOW_RATING_KEY` are Plex identifiers, **not show names**. The examples above are the existing **standard Shuffle** links, not PowerShuffle commands. PowerShuffle starts from its dedicated show-detail action and requires the PowerLink companion.

Home Assistant can combine these actions with its existing ADB entities, dashboards, scenes, wake scripts and presence automations. PowerPlay handles the media request; Home Assistant determines **which TV** to use and **how to turn it on**.

</details>

## Compatibility

PowerPlay targets **Fire OS 7/8** and uses **ExoPlayer / Media3**. PowerShuffle needs PowerPlay 1.4.0+ and PowerLink 0.3.0+; normal Plex playback does not require PowerLink.

<details>
<summary><strong>Supported hardware, app IDs and build checks</strong></summary>

| Item | Support |
| --- | --- |
| Target hardware | Amazon Fire TV / Fire TV Stick |
| Fire OS | 7 and 8 |
| Release APK | Signed `armeabi-v7a` (32-bit ARM) |
| Video | ExoPlayer / Media3 with bundled codec support; no MPV runtime in the Fire TV APK |
| Audio | Decoded PCM, available passthrough, optional experimental Pro Logic I-compatible matrix |
| Audio/video calibration | Local per-device and per-audio-mode timing offset; 60 fps timing ruler on 2.2.1+ |
| App ID | `com.power.powerplay` |
| Deep link scheme | `powerplay://` |
| PowerShuffle companion | PowerLink 0.3.0 or later in Home Assistant |

Published release workflows verify the APK identity, signature, architecture and source artifacts. Automated CI **does not replace** testing controls, playback and quality mapping on actual Fire Sticks.

</details>

## About the project

PowerPlay began as a Plezy fork for remote-friendly Plex playback, then grew into an independent Fire TV client focused on predictable playback, smart shuffle and room-to-room continuity.

<details>
<summary><strong>Origin story and technical design</strong></summary>

PowerPlay started with a simple goal: let Home Assistant start a Plex show's **continuous shuffle on a Fire Stick** without navigating the app by hand.

That experiment grew into an independent Fire TV client. The original Plezy fork was refined for movies and television, responsive D-pad controls, predictable startup and playback, and lighter background work. Audio diagnostics, device-specific A/V calibration and opt-in legacy surround support help adapt playback to different home-theater chains. The Fire TV edition uses **ExoPlayer / Media3** rather than the former MPV runtime, and keeps its own application ID (`com.power.powerplay`) and `powerplay://` deep links so it can coexist with Plezy.

Today PowerPlay brings together three things: a focused Plex viewing experience, **PowerShuffle** for episode rotation without unwanted repeats, and **PowerLink** for moving a playing queue between rooms. Upstream Plezy fixes are evaluated selectively rather than incorporated automatically.

</details>

## Version history

See [the latest release](https://github.com/The-Power-0/PowerPlay/releases/latest) for current downloads and changes, or expand the milestones below.

<details>
<summary><strong>Full PowerPlay version history</strong></summary>

PowerPlay versions begin with the independent 1.0.0 rebrand. Pre-1.0 Plezy-based builds are documented in the [legacy archive](docs/archive/README.md).

| Version | Milestone |
| --- | --- |
| **[2.3.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.3.1)** | **Seasonal artwork:** Christmas SVG master and in-app marks, optional experimental Fire TV icon/banner switching with safe exit and restoration. |
| **[2.3.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.3.0)** | **Seasonal colors:** manual Christmas palette, automatic December colors, saved regular palette restoration and one seasonal toggle. |
| **[2.2.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.2.1)** | **A/V calibration redesign:** timing ruler, sustained tone, directional corrections, saved/tuned A/B comparison and safer rapid preview updates. |
| [2.2.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.2.0) | Selective Plezy HDR/refresh-rate, navigation, Plex reliability and profile fixes; initial device-local standard/Pro Logic sync calibration. |
| [2.1.3](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.1.3) | Broader multichannel PCM and decoder recovery for the Pro Logic matrix; support up to 12 input channels. |
| [2.1.2](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.1.2) | Preserve AC3/E-AC3 decoder channels with bundled FFmpeg fallback for opted-in matrix processing. |
| [2.1.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.1.1) | Actual matrix activity, PCM channel counts and processing diagnostics in the player overlay. |
| [2.1.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.1.0) | Experimental opt-in Pro Logic I-compatible Lt/Rt matrix and individual speaker test. |
| [2.0.2](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.0.2) | **Production artwork:** full-detail approved v10 SVG across launchers, all 23 icon styles, splash, TV banners and README, with lossless raster exports. |
| [2.0.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v2.0.0) | **Visual rebrand:** blue-purple equilateral play glyph, fresh Fire TV launcher/splash and 23 updated alternate icons, localized PowerPlay labels and companion PowerLink identity. |
| [1.4.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.4.0) | **PowerShuffle**: per-profile show rotations, two skip durations, completion tracking, automatic cycle rollover, Home Assistant management and handoff continuity. Companion: PowerLink 0.3.0. |
| [1.3.10](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.10) | Holds the destination screen awake while a PowerLink queue and first video frame initialize. |
| [1.3.9](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.9) | Repairs destination-picker focus and D-pad navigation. |
| [1.3.8](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.8) | Repairs the Fire TV pairing keyboard, field and button navigation. |
| [1.3.7](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.7) | Adds the in-player PowerLink picker and per-device pairing. |
| [1.3.6](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.6) | Improves destination playback takeover and source pause confirmation. |
| [1.3.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.1) | Restores episode labels and thumbnails in imported queues. |
| [1.3.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.3.0) | Introduces PowerLink queue transfer, exact positions and 1080p/4K matching. |
| [1.2.4](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.2.4) | Transparent splash artwork and four additional themes. |
| [1.2.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.2.1) | D-pad focus scrolling stability. |
| [1.2.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.2.0) | Six curated themes and OLED appearance. |
| [1.1.2](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.1.2) | Splash-screen background and branding alignment. |
| [1.1.1](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.1.1) | Hardware-aware `[4K]` library defaults. |
| [1.1.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.1.0) | Fire TV playback defaults and startup refinements. |
| [1.0.0](https://github.com/The-Power-0/PowerPlay/releases/tag/powerplay-v1.0.0) | First independent PowerPlay package, purple branding and Plex-only Fire TV build, based on **Plezy 2.25.0**. |

For full changes and older versions, see [all releases](https://github.com/The-Power-0/PowerPlay/releases). The original Plezy baseline is **2.25.0**, not the outdated 2.24.0 reference found in some historical descriptions.

</details>

## Builds, source & license

PowerPlay is an independent derivative of [Plezy by edde746](https://github.com/edde746/plezy), distributed under the [GNU GPL v3](LICENSE). Original attribution and applicable third-party notices are retained; [the upstream README](UPSTREAM-README.md) remains available for background.

<details>
<summary><strong>Release packaging, source archives and validation</strong></summary>

Each recent release includes the signed APK, a **version-matched source archive**, bundled native-source inputs and a checksum manifest. Use those attachments, **not GitHub's automatic source ZIP**, to locate the source corresponding to a published APK. The signing key is not distributed. Release production uses a [candidate workflow](.github/workflows/powerplay-release-candidate.yml), a separate [publish workflow](.github/workflows/powerplay-publish.yml) and [release metadata](.github/powerplay/release.json).

</details>

The project does not claim that every transitive native-dependency licensing, source-supply or trademark question has been fully audited or cleared. Check applicable obligations before redistributing.

<div align="center">

<img src="docs/artwork/powerplay-icon.svg" width="120" alt="PowerPlay icon" />

*Pick a show. Press play. Let PowerPlay handle the rest.*

</div>
