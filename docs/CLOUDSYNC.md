# ☁️ Enabling iCloud sync (CloudKit)

All-in-Notes stores notes with **SwiftData**, which can sync across a user's devices through
**CloudKit** with very little code. It's **off by default** because turning it on requires an
**Apple Developer account** (the iCloud container capability can't be enabled without one), and
enabling the code path without the entitlement makes the app crash on launch.

The code is already wired for it — flip one flag once your account is set up.

## What's in place

`PlannerApp.swift` builds its `ModelContainer` from a flag:

```swift
private static let cloudSyncEnabled = false   // ← set to true after setup below

// when true:
ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .automatic)
```

The model is already CloudKit-friendly: SwiftData's CloudKit backend requires that relationships
are optional and attributes have defaults/are optional — which the `Note`/`ContentBlock`/
`MediaAttachment`/`Tag` models satisfy.

## Steps to turn it on (requires a paid Apple Developer account)

1. **Enable capabilities** in Xcode → *Signing & Capabilities* for the `Planner` target:
   - Add **iCloud** → check **CloudKit** → create/select a container, e.g.
     `iCloud.com.saurabh.Planner`.
   - Add **Background Modes** → check **Remote notifications** (so pushes trigger a sync).
2. **Set your team** and a bundle id that matches the container.
3. In `PlannerApp.swift`, set `cloudSyncEnabled = true`. If you used a named container, switch
   `.automatic` to `.private("iCloud.com.saurabh.Planner")`.
4. Build to a **real device** signed into iCloud (the simulator's CloudKit support is limited).
5. In the **CloudKit Console**, you'll see the schema auto-created on first run; promote it to
   Production before shipping.

## Media & sync note

Photos/videos are stored as `MediaAttachment` data / files. Large binaries sync but count against
the user's iCloud storage and can be slow on cellular. For production, consider storing large
media as CloudKit `CKAsset`s or in the user's iCloud Drive and syncing only references — a good
follow-up once basic sync is proven.

> Until you have a Developer account, leave `cloudSyncEnabled = false`; the app runs fully
> locally with on-device SwiftData storage.
