DjPro Extended Display Mock Dev Pack
This pack contains mock implementations in Swift, Objective-C, plugin manifest, internal header, and UI spec.


Proposed Roadmap for Official Extended Display Support

Phase 1 – Renderer Exposure

Expose renderCompositeFrameWithSize through public SDK.

Provide public struct for deck metadata (BPM, Key, Phase, Transport state).

Phase 2 – External Display Window

Add a toggle to Settings → Display → “Enable Extended Deck View”.

Auto-detect HDMI/USB-C displays via UIScreen / WinUI3 DisplayManager.

Phase 3 – UI Skins

Community-created XML skins for:

Full waveform

Dual-deck view

Mixer-only

Crowd-facing visualiser

Phase 4 – Hardware Integration

Allow MIDI feedback to update the external screen.

Support minimal transition latency (target <6 ms).

Phase 5 – API Release

Public SDK for third-party skins and companion apps.
