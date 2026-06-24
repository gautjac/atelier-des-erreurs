# Atelier des Erreurs

> *Ta première idée était trop prudente.*

A native **macOS** studio that takes your finished work and deliberately **breaks it ten ways** a bold artist might — wrong crop, wrong key, cut the first line — and asks you to pick which "mistake" is secretly better. A tool that argues your first instinct was too safe.

Built for Jac (filmmaker / musician). FR-first, with an EN fallback. Darkroom / mutation-lab aesthetic: near-black base, electric-magenta mutation accent, chartreuse approval accent, monospace tile labels.

---

## Two work modes

### 1. Image mode
Drag-drop or open an image. The app generates **ten deterministic "productive mistakes" locally** via Core Image — no network, same input → same gallery:

| Code | Mistake |
|---|---|
| `CADRAGE·HORS·CENTRE` | Aggressive off-center crop |
| `DÉSATURÉ` | Strip the color |
| `GRAIN·LOURD` | Heavy film grain |
| `PLAN·HOLLANDAIS` | 12° Dutch tilt |
| `TEINTE·DÉCALÉE` | Bold hue shift |
| `INVERSÉ` | Negative / colour invert |
| `POSTÉRISÉ` | Posterize to 4 levels |
| `CONTRASTE·EXTRÊME` | Crush the midtones |
| `SUREXPOSITION` | Over-expose + bloom |
| `FLOU·PUIS·SURPIQÛRE` | Blur, then over-sharpen |

A gallery sits beside the original. Click any tile to **compare full-size against the original** with a draggable before/after wipe. **Star** favorites. **Export** the chosen variant as a full-resolution PNG. Each tile shows what mistake it is and a one-line provocation for why it might be better.

### 2. Text mode
Paste a paragraph. Generate **ten local, deterministic mutations** (no key required):

`COUPE·1RE·PHRASE` · `COUPE·DERNIÈRE` · `SANS·ADJECTIFS` · `ORDRE·INVERSÉ` · `PRÉSENT·FORCÉ` · `TOUT·MINUSCULE` · `MOITIÉ·IMPAIRE` · `FRAGMENTS·SECS` · `SANS·LIAISONS` · `UNE·SEULE·PHRASE`

Mutations appear as side-by-side cards with the original. **Star** favorites, **copy** the chosen one to the clipboard.

**With a Claude key**, the studio *also* offers four richer AI mutations: `INVERSE·LA·THÈSE` (invert the claim), `CHANGE·DE·VOIX` (change the POV), `RETOURNE·LA·FIN` (swap the ending), `30%·PLUS·MÉCHANT` (shorter and meaner).

### 3. La critique (optional, needs key)
A single Claude call that argues, in 2–4 sharp Québécois sentences, *why your original instinct was too safe*, then names which mutation it would pick and why. Works in both modes (it sees the image in image mode).

---

## Claude is optional

The **core image and text features work fully with no key**. A key only unlocks the richer AI text mutations and *La critique*. The key is stored in the **Keychain**, never written to disk in plaintext, and never sent anywhere but Anthropic's API (`claude-opus-4-8`). Set it in **Réglages** (⌘,). No key is ever committed.

---

## Build & run

Native macOS app (AppKit-backed SwiftUI, **not** Catalyst). Project is generated with [XcodeGen](https://github.com/yonyz/XcodeGen) from `project.yml`.

```bash
brew install xcodegen        # if missing
cd ~/Claude/apps/atelier-des-erreurs
./gen.sh                      # generate AtelierDesErreurs.xcodeproj
./run-mac.sh                  # build (Debug), sign, and launch on macOS
```

`run-mac.sh` keeps DerivedData out of any iCloud-synced folder (iCloud stamps extended attributes that break `codesign`).

### Tests
Pure-logic engine tests (sentence surgery, the ten image transforms, JPEG sizing, AI metadata):

```bash
xcodebuild -project AtelierDesErreurs.xcodeproj -scheme AtelierDesErreurs \
  -destination 'platform=macOS' -derivedDataPath /tmp/atelier-dd test
```

---

## Layout

```
Sources/
  AtelierApp.swift            App entry + commands
  Design/Theme.swift          Darkroom palette + type
  Models/
    Loc.swift                 FR-first / EN-fallback strings
    AtelierStore.swift        Single source of truth (@MainActor)
  Engine/
    ImageMutations.swift      10 deterministic Core Image mistakes
    TextMutations.swift       10 deterministic text mutations
  AI/
    Keychain.swift            Keychain wrapper for the optional key
    OpusClient.swift          Forced-tool Anthropic Messages client
    AIFeatures.swift          AI mutations + La critique
  Views/
    RootView.swift            Header, mode switch, mutation glyph
    Components.swift          Buttons, labels, critique panel
    ImageModeView.swift       Drop zone, gallery, tiles
    ImageCompareView.swift    Full-size before/after wipe
    TextModeView.swift        Input, mutation cards
    SettingsView.swift        Key entry (Keychain)
    OnboardingView.swift      The philosophy, three beats
  Resources/                  Info.plist, entitlements, asset catalog, icon
Tests/EngineTests.swift       Engine unit tests
```

---

*Part of Jac's Atelier. Local-first, FR-first, GitHub-only.*
