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
