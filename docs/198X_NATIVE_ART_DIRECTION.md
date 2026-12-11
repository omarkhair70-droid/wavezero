# WaveZero 198X - Native art direction / Stage 01

Status: implementation branch; not a Play release. Target: a premium Egyptian cultural experience and a durable local/offline music product, without a fake music catalogue or simulated audio measurements.

## Design thesis
A fictional 1980s high-fidelity listening device, not a neon skin. A warm paper chassis, satin metal, graphite and phosphor amber display, oxide-red marks, rectangular mechanical controls, typography with deliberate hierarchy and restrained motion. Preserve real album art, native playback, and legible text. The cassette housing is decorative; progress and transport status are actual existing state.

## Stage 01
- Persisted opt-in 198X edition, exposed in consumer Settings > Appearance.
- Product masthead, Home panel, actual Now card, persistent mini-player, bottom navigation, full-player artwork housing and transport controls.
- Shared panel foundations use the 198X chassis when enabled; no new playback implementation.
- Existing presets, tabs, callbacks, library and queue remain available.
- No sponsor marks or implied endorsement. No user uploads or new permissions.

## Next stages / acceptance gates
02. Library, Search, Collections, Device Music, Queue, Downloads, History, Storage, Settings and all empty/loading/error states: individual editorial compositions and shared components.
03. Full listening surface: progress/timing, EQ, crossfade, accessible transport, interaction and tactile choreography; no fabricated meters or DSP.
04. Android device review: 320-760dp, larger type, TalkBack, reduced motion, dark/light system settings, local playback and notification/lock screen, offline, queue restore.
05. Campaign-ready real-device captures, independent interactive installation concept, approved brand materials only. Signed AAB only after explicit review.

Do not replace the Media3 engine, navigation routes, queue ownership, permissions, or Play identity for visual work. Keep changes reviewable in PRs. No claim of physical prototype, production readiness, or confirmed sponsorship.


## Stage 02 / Instrument architecture
Reference study: Sony TPS-L2 (introduced 1979, early 1980s object) for portable listening and mechanical hierarchy: https://music.si.edu/object-day/sony-tps-l2-walkman-cassette-player
Roland TR-808 (1980) for meaningful colored controls and sequential composition: https://www.roland.com/global/promos/roland_tr-808/
Bang & Olufsen Beocenter 9000 (1986) for restrained metal/glass, clear primary controls and progressive disclosure: https://www.bang-olufsen.com/en/sg/story/years-of-magic

These are historical design references only. Original glyphs, instrument panels and index rows are painted by Flutter. No third-party brand graphics, copyrighted photographs, music, or logos are bundled.

Stage 02 implementation: distinct archive, search, tapes, play program, offline archive, storage bank, listening log and control panel visual compositions. Shared controls, glass panels, choice chips, input shapes, original vector glyphs and empty-state readouts respond to the persisted 198X edition. Existing route and callback ownership is retained. Device Music remains the existing library source, not a parallel data store. Developer and specialist surfaces still need individual review; stage 02 is not a production visual lock.


## Stage 03 / Analog interaction and motion
- Mechanical keys: stable touch target, 72 ms press / 125 ms release, 2 dp travel, focus ring, immediate disabled and cancellation handling; no second playback command. Existing action callbacks remain authoritative.
- Cassette reels: original vector mechanism derived from native playback position. Interpolates only a small forward sample change while playing, snaps on discontinuities, and freezes when native position is stationary. Tape-fill illustration uses known duration/progress, not real tape geometry. No invented VU, waveform or audio amplitude.
- Native transport clock with elapsed/duration values and an explicit unknown duration; seek retains the original Slider callbacks and accessible time formatting.
- Consumer page entrance: 210 ms single-child fade/slide, not two live playback surfaces. Reduced-motion/accessibility settings disable decorative travel and reel rotation. Other presets remain on their existing motion system.
- Physical haptic feel, animation smoothness on Android, real audio and lifecycle performance still require device acceptance. No native audio engine, playback permissions, track ownership, or release identity changes.


## Stage 04 / Signature listening experience
- The 198X edition exposes a Sound Console through both Now Playing and consumer Settings. The older editions keep their existing surface.
- Profile selection uses the app-owned persisted profile and the existing native playback bridge. Requested settings are labeled separately from applied, pending, unsupported, and failed native results.
- The existing ten-point Custom EQ uses an original instrument-style gain graph, explicit draft/apply and calculated preamp headroom. This graph depicts requested settings, not a live spectrum or measured frequency response. Android still maps those points onto the available hardware bands.
- Native custom curve acknowledgement is forwarded to app state without a second native apply. ReplayGain, mono, channel balance and crossfade reuse the original controls and native methods; failed balance changes restore the last confirmed value. Balance commits on slider release rather than during drag. No unsupported-control writes after unsuccessful initial reads.
- No new DSP algorithms, virtual tape saturation, amplitude meters, new permissions or external assets. Actual acoustic behavior, hardware-dependent EQ mapping, sound quality, latency and lifecycle behavior remain Android device acceptance gates.


## Stage 05 / The Night We Never Lived
The independent 198X cultural series is accessible from the analog Home and Now Playing screens. It is optional and does not change library, playback, navigation tabs or existing editions.

Memory Tapes: a guided listen/name/keep ritual, title and optional private note, an optional explicit snapshot of the current track and artist label, and three original cassette-sleeve palettes. Bounded local archive (60 items, no automatic eviction), persistence, reopen and confirmed deletion. The note and any audio are excluded from cover and public caption. The archive is app-local preferences, not encrypted; Android backup is already disabled by the host. Exported files or copied text are outside the archive's deletion control.

PNG export uses the existing Android Storage Access Framework document picker with a bounded binary payload; no new permissions, source audio or external service. Cancellation does not affect the saved memory. This is a consumer in-app experience, not an actual venue, ticket, commissioned sponsor campaign, recorded sound installation or partner agreement. The physical movement-to-sound installation, fabrication, event production and any branded deployment need separate implementation and approval. No logos, names or claims of Red Bull/In Your Shoe sponsorship are used in app.

## Stage 06 / Device acceptance (in progress)
- Connected device: Samsung SM-A266B, display 1080x2340. Existing WaveZero Play installation version 1.1.0 / 3 is preserved.
- Opt-in debug-only identity: set WAVEZERO_198X_PREVIEW=1 before flutter build apk --debug --target-platform android-arm64. Expected package com.omarkhair.wavezero.preview198x, label WaveZero 198X Preview. Inspect package before adb install. Do not uninstall, clear or replace the existing Play package.
- CI run 48888796610 passed analysis and all 313 tests; AAB failed due to Java 25.0.5 / Gradle 8.14.3 incompatibility. The workflows pin Java 21 and Flutter JDK; new AAB verification remains open.
- Acceptance requires launch, 198X theme, actual playback/seek, Sound Console acknowledgement, Memory Tapes creation/reopen/PNG export, and real device visual QA. No signed AAB or Play release until approved.

