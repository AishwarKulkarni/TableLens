---
id: T001
title: "AR tech stack research — Flutter Web + Android"
type: research
status: done
assigned: -
blocked-by: []
blocks: [T005]
---

## Question

What is the best Flutter-compatible approach for showing a 3D GLB model overlaid on a live camera feed, working on **Flutter Web (Chrome/Safari mobile)** and **Flutter Android**?

Specifically, resolve:

1. **Flutter Web**: Can we embed the `<model-viewer>` web component (Google's standard AR/3D viewer) inside a Flutter Web app via `HtmlElementView` or `platform_view`? Does it support camera-overlay AR mode on mobile Chrome? What are the device/browser constraints?

2. **Flutter Web fallback**: If `model-viewer` AR mode isn't supported on a device (e.g. Safari iOS, older Android), what's the graceful fallback — a 3D model on a plain background, or a photo?

3. **Flutter Android**: Which Flutter package supports ARCore-based camera overlay with GLB rendering? Candidates: `ar_flutter_plugin`, `arcore_flutter_plugin`, `flutter_arkit`. Which is most actively maintained as of 2025–2026?

4. **GLB loading**: What's the recommended way to load a GLB file from a Supabase Storage URL into the chosen AR renderer?

5. **Performance**: Any known frame-rate or memory constraints for GLB files in Flutter Web on mid-range Android phones?

Produce a concise decision table: per-platform, recommended package/approach, known limitations, fallback.

## Findings

### Decision Table

| Platform | Package | AR Mode | Limitations | Fallback |
|---|---|---|---|---|
| Flutter Web — Android Chrome | `model_viewer_plus ^1.12+` | Scene Viewer (ARCore) or WebXR | Requires Google Play Services for AR | 3D on background |
| Flutter Web — iOS Safari | `model_viewer_plus ^1.12+` + USDZ sidecar | AR Quick Look (native app hand-off) | USDZ file required; no DOM/custom UI in AR; non-Safari iOS fails | 3D on background (GLB) |
| Flutter Android (native) | `flutter_sceneview ^4.60+` | ARCore + Filament renderer | minSdk ≥ 24; ARCore-capable device required | `model_viewer_plus` WebView |

### Key decisions

- **Abandoned packages**: `ar_flutter_plugin`, `arcore_flutter_plugin` — do NOT use. Both abandoned ~2022, break on Dart 3 + AGP 8.
- **Recommended Web**: `model_viewer_plus` — wraps `<model-viewer>` via `HtmlElementView`; handles Web/Android/iOS in one package.
- **Recommended Android native**: `flutter_sceneview ^4.60+` — wraps modern SceneView SDK (Filament + ARCore), actively maintained.
- **Fallback hierarchy**: AR overlay → 3D on background → Dish photo.
- **GLB performance budget**: ≤ 50k triangles, ≤ 3 MB after Draco compression, textures ≤ 1024 px, one GLB loaded at a time.
- **Supabase GLB loading**: `client.storage.from('dish-models').getPublicUrl(path)` — served via global CDN; upload with `cacheControl: '31536000'`.

### Open questions (blocking T005 design)

1. Do we generate USDZ sidecars for iOS AR in v1, or skip iOS AR and show 3D-on-background only?
2. Is a native Android app (flutter_sceneview) needed in v1, or does Flutter Web + Scene Viewer suffice?
3. Who/what performs Draco compression: venue owner manually, client-side pre-upload, or a Supabase Edge Function post-upload?
