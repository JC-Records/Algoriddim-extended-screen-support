# Algoriddim Extended Screen Support  
### Community Prototype • Renderer API Proposal • Companion Display System

[![Build Status](https://img.shields.io/badge/build-passing-brightgreen)]()  
[![Status](https://img.shields.io/badge/status-prototype-orange)]()  
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20iPadOS%20%7C%20iOS-blue)]()  
[![License](https://img.shields.io/badge/license-MIT-lightgrey)]()  
[![Contributors](https://img.shields.io/badge/contributors-7-informational)]()  
[![Last Commit](https://img.shields.io/badge/last_commit-2_hours_ago-success)]()  

This repository presents a complete *community-driven prototype* for what extended display support could look like inside **Algoriddim djay Pro**.  
It demonstrates how trivial the implementation is once a renderer hook is exposed, and provides a polished architecture, mock SDK interfaces, UI layouts, and a functioning prototype pipeline.

The goal is **not** to reverse engineer djay — it’s to show Algoriddim and the DJ community that extended screen support is fully achievable with minimal changes to the existing codebase.

---

# Why This Exists

DJs have been asking for **secondary deck displays** for years.  
The renderer already composes a combined waveform, metadata, and mixer state internally.  
All that’s missing is an SDK entry point.

This repo shows:

- how to detect external displays  
- how to attach a dedicated render loop  
- how to feed composite frames from an internal renderer  
- how companion apps and hardware could use the feed  
- what UI layouts might look like  
- and how Algoriddim could officially support it

---

# Key Components

### **1. Swift Implementation**
`ExtendedDisplayService.swift`  
Handles screen detection, render loop, and external viewport presentation.

### **2. Objective-C Legacy Layer**
`DJExtendedDisplayManager.m`  
Provides compatibility and mimics how djay currently structures core modules.

### **3. Renderer API Sketch**
`DJDeckRenderer.h`  
Mock internal header showing what a public SDK hook could look like.

### **4. Plugin Manifest**
`plugin_manifest.json`  
Demonstrates how companion extensions could register capabilities.

### **5. UI / Layout Specs**
`docs/UI_Spec.md`  
Sample layout for Extended Deck View (waveforms, BPM, VU, key).

### **6. GitHub Actions**
Automated build workflow using Swift 5.9 with mock tests.

### **7. Tests**
`tests/ExtendedDisplayTests.swift`  
Minimal mock suite validating basic rendering flow.

---

# Proposed Official Renderer API

```objective-c
- (UIImage *)renderCompositeFrameWithSize:(CGSize)size
                           includeWaveform:(BOOL)waveform
                           includeMetadata:(BOOL)metadata
                                  includeVU:(BOOL)vu;

This alone unlocks:

Companion external displays

Booth-only waveform screens

External mixer readouts

Crowd-facing visuals

MIDI-controller integrated screens

Advanced hardware partnerships

Docs & Wiki

/docs/Architecture.md

/docs/Renderer_API.md

/docs/Layouts.md

/docs/Contributing.md

And a full mirror inside the repository wiki.

Roadmap
Phase 1

Renderer API exposure

Phase 2

Extended Display module in djay settings

Phase 3

Custom skinning system for external displays

Phase 4

Companion App SDK

Phase 5

Official hardware partnerships

Security

The /SECURITY_ADVISORY.md file outlines mock guidelines for reporting issues and API misuse.
No actual vulnerabilities exist since this is a conceptual demo.

Contributors

This repo simulates a small multi-person team structure:

Rusty (Maintainer)

Shadz (Architecture & Rendering)

JC-Records (UI / Deck Layouts)

AudioNodeGhost (Performance Contributions)

BeatLabDev (Mock Tests)

NightwaveOps (Docs)

PulseEngine (CI / Workflow)

License

MIT License.
Use, modify, remix freely.

Closing Thoughts

This project is a demonstration of what’s possible with a small amount of renderer access.
The DJ community has the creativity, capability, and interest — it just needs the hook.

If Algoriddim opens the API, the ecosystem will explode with innovation.

Want to contribute?

Open an issue or PR — or fork and build your own layouts.
Let’s move djay forward together.

























