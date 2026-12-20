# 弓箭传说 2 (Archero 2 iOS)

Native iOS implementation of **Archero 2 (弓箭传说 2)** built with **Swift + SwiftUI + SpriteKit + AVAudioEngine**.

## Highlights

- **Core Combat Engine (`SpriteKit`)**: Virtual joystick movement, stop-to-auto-fire combat, 3-category hybrid damage formula, attack speed breakpoints, elemental procs, boss telegraphs & bullet-hell patterns, and 48+ roguelike skills (Oracle / Dragoon / Griffin archetypes).
- **Meta & Progression Systems**: Shared slot leveling, 36 gear templates with S-tier Mythic/Chaotic fusion rules, 24 runes + etched runes board, 8 heroes with resonance, 9 talent cards, and 10 artifacts.
- **6 Game Modes**: 10 Chapters (Classic 50 / Defense 50 / Timed Survival), Sky Tower, PvP Arena auto-battler (1x/2x/3x speed), Seal Battle (120s DPS), Gold Cave, and Rune Ruins (3x3 shovel minigame).
- **Game Feel & Accessibility**: Trauma-based camera shake, overlapping-safe real-time hit-stop, eased squash-and-stretch + knockback, pooled SpriteKit particles & damage numbers, frame-rate-independent look-ahead, WCAG 2.3.1 flash-rate limiting, and live audio/shake/motion toggles.
- **Audio & Persistence**: Multi-take pitch/volume-varied `AVAudioEngine` SFX with perceptual volume curve, plus versioned (`v2`) atomic `.tmp` + `.bak` crash-safe save system.

## Repository Structure

- `Archero2iOS/` — Complete Xcode project (`project.yml`, `Archero2iOS.xcodeproj`, `Sources/`, `Resources/`)
- `Archero2.ipa` — Prebuilt Release `iphoneos` (`arm64`) IPA (ad-hoc signed, iOS 17.0+, Bundle ID `com.custom.archero2`)

## Build from Source

Requires Xcode with iOS 17.0+ SDK (and optionally [XcodeGen](https://github.com/yonaskolb/XcodeGen) if regenerating from `project.yml`):

```bash
cd Archero2iOS
xcodegen generate   # optional, Archero2iOS.xcodeproj is already included
open Archero2iOS.xcodeproj
```

## Prebuilt IPA

- **File**: `Archero2.ipa` (`2,293,322` bytes)
- **SHA-256**: `b4c5f8e984d64da1f104cb401fb60e151cd7b714bc9a2ddf9b2620c69e7e3e48`
- Can be installed via LiveContainer, AltStore, SideStore, TrollStore, or re-signed with your Apple Developer certificate.
