# 📝 All-in-Notes

A fast, block-based note-taking app for iOS, built with **SwiftUI** and **SwiftData**. Notes are
composed of ordered **content blocks** — rich text, photos, videos, and voice notes — so you can
mix media and writing freely.

<p align="center">
  <img src="docs/screenshots/01-home.png" alt="Home" width="300" />
</p>

## ✨ Highlights

- **Block editor** — rich text (bold/italic/underline/bullets) interleaved with media blocks.
- **🆕 Multiple images, positioned like text** — add several photos at once and place them exactly
  where you're writing (not just at the end), then reorder any block.
- **Voice notes** with a live waveform recorder and playback review.
- **Custom tags** — colour-coded categories you create and manage.
- **SwiftData** persistence, ready for **iCloud sync** (see below).

## 🆕 What's new in this iteration

![Inline images & reorder](docs/screenshots/02-inline-images-reorder.png)

- **Multi-image insert** — the photo picker now selects up to 10 images at once
  (`NoteDetailView`), and each is inserted **at your cursor position**, not appended. Tracking the
  active block (`ActiveTextViewManager.activeBlockId`, set via a new `onBeginEditing` hook on
  `RichTextEditor`) is what lets media land where you're typing.
- **Reposition any block** — long-press a block (great for an image) to **Move Up / Move Down /
  Delete** via a context menu, so images truly behave "like a piece of text."
- Video and voice notes are inserted at the cursor too, for consistency.
- **iCloud sync scaffolding** — `PlannerApp` builds its `ModelContainer` with a one-flag CloudKit
  toggle; see **[docs/CLOUDSYNC.md](docs/CLOUDSYNC.md)**.

> The animated first screen (the cursive-loop header in `AllNotesView`) was intentionally left
> untouched.

## 🏗 Architecture

```
Planner/
├── Models/            # SwiftData @Model types
│   ├── Note.swift         # ordered [ContentBlock], insert/move/remove helpers
│   ├── ContentBlock.swift # text | photo | video | voiceNote (+ rich text data)
│   ├── MediaAttachment.swift
│   └── Tag.swift          # name + colour (custom tags)
├── Views/
│   ├── AllNotes/      # home (animated header — do not modify the animation)
│   ├── NoteDetail/    # the block editor
│   │   ├── NoteDetailView.swift      # orchestrator: picker, insert-at-cursor
│   │   ├── Blocks/                   # Text/Photo/Video/VoiceNote block views + editor
│   │   └── Components/               # RichTextEditor (UIViewRepresentable), ActiveTextViewManager
│   ├── Tags/          # custom tag management
│   └── ...
├── Services/          # MediaManager, VoiceRecorder
└── PlannerApp.swift   # app entry + ModelContainer (CloudKit toggle)
```

## 🛠 Build & run

Open `Planner.xcodeproj` in Xcode and run on an iOS 26+ simulator or device.

```bash
# CLI build (what CI would run)
xcodebuild -project Planner.xcodeproj -scheme Planner \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

> **Swift version:** the project uses the Swift 5 language mode, which compiles cleanly on the
> current Xcode 27 / Swift 6.x toolchain — no migration is required to build on the latest tools.
> Adopting the full Swift 6 *strict-concurrency* language mode is a separate, larger effort (it
> surfaces many `@MainActor`/`Sendable` requirements) and isn't needed for correctness here.

## 🎤 What to explain in an interview

**1. "How do images get positioned inline?"** Notes are an ordered array of `ContentBlock`s. The
model always supported `insertBlock(at:)` and `moveBlock(from:to:)`; the UI just appended. I added
active-block tracking — `RichTextEditor` fires `onBeginEditing`, `TextBlockView` records the block
id in `ActiveTextViewManager`, and `NoteDetailView` inserts picked media right after that block.
Long-press gives Move Up/Down to fine-tune.

**2. "Why SwiftData, and how does iCloud fit?"** SwiftData gives typed `@Model` persistence with
relationships and cascade deletes. Its CloudKit backend needs optional relationships + defaulted
attributes (which the models already satisfy), so syncing is a `ModelConfiguration(cloudKitDatabase:)`
flag away — gated behind an Apple Developer entitlement.

**3. "How is rich text stored?"** Each text block keeps an `NSAttributedString` serialized as RTFD
in `richTextData`, plus a plain-text mirror for search/preview. `ActiveTextViewManager` applies
bold/italic/underline by toggling font traits / underline attributes on the focused `UITextView`.
