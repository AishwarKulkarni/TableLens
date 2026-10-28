---
id: T005
title: "AR Viewer UX spec — swipe, 3D overlay, cart flow"
type: prototype
status: done
assigned: -
blocked-by: [T001]
blocks: []
---

# T005: AR Viewer UX Spec — Swipe, 3D Overlay, & Cart Flow

## Prototype Artifact
- **Interactive UI Prototype**: Located at [`prototypes/t005_ar_viewer/index.html`](../../prototypes/t005_ar_viewer/index.html)
- **Execution**: Self-contained, zero-dependency HTML5 application. Double-click to open in any modern browser, or serve via `python -m http.server 3000`.
- **Variants Provided**: 3 structurally distinct archetypes switchable via URL search param (`?variant=A|B|C`) and the floating bottom switcher bar (or `←` / `→` arrow keys).
- **Live State Surface**: Dedicated reactive State Inspector panel displaying route param, active category, dish metadata, in-memory cart table, and action log stream.

---

## 🎨 Evaluated UI Variants

```
+----------------------------------------------------------------------------------------------------+
|                                      TABLELENS AR VIEWER VARIANTS                                  |
+---------------------------------+----------------------------------+-------------------------------+
| VARIANT A: Floating Lens        | VARIANT B: Spatial HUD & Rail    | VARIANT C: Split Stage Deck   |
| (Selected Default)              | (Spatial Viewfinder Focus)       | (High-Throughput Menu Deck)   |
+---------------------------------+----------------------------------+-------------------------------+
| [9:41           5G 100%]        | [9:41           5G 100%]         | [9:41           5G 100%]      |
| [Trattoria Bella | Table 4]     | [● ARCore 60 FPS | Table 4]      | +---------------------------+ |
| [🥗 Starters] [🍝 Mains] [🍰]   |                                  | | Live AR Stage (45%)       | |
|                                 | [🥗]  +------------------------+ | | [Table 4]             [⛶] | |
|             ( 3D )              | [🍝]  |    [   3D Reticle   ]  | | |          ( 3D )           | |
|         Margherita Pizza        | [🍰]  |    Margherita Pizza    | | +---------------------------+ |
|         [Touch to Rotate]       | [🍷]  +------------------------+ | [Starters] [Mains] [Desserts] |
|                                 |                                  | +---------------------------+ |
| +-----------------------------+ | +------------------------------+ | | Margherita Pizza     ₹450 | |
| | Margherita Pizza       ₹450 | | | (🍕) (🍝) (🥖) (🍤)          | | | [- 1 +]                   | |
| | Basil, buffalo mozzarella   | | | [Filmstrip Dish Carousel]    | | +---------------------------+ |
| | ● VEG   ●●○          [Add+] | | +------------------------------+ | | Truffle Fettuccine   ₹590 | |
| +-----------------------------+ | | 2 items • ₹780 [View Order →]| | | [+ Add]                   | |
|                         [🛒 3]| +--------------------------------+ | [Table 4: ₹1,040 | Review 🛒] |
+---------------------------------+----------------------------------+-------------------------------+
```

### Recommendation & Verdict
- **Winning UX Archetype**: **Variant A ("Floating Lens")** is selected as the primary user experience for TableLens v1. It maximizes live camera real-estate, provides an unobstructed view of 3D dish models on the customer's actual table, and feels familiar to smartphone users accustomed to modern camera/social lens apps (Instagram, TikTok).
- **Hybrid Adaptation**: We adopt the **persistent order status ribbon** from Variant B when the cart has items, and borrow Variant C's **direct stepper controls** inside the cart bottom sheet.

---

## 📱 Detailed Interaction Specifications

### 1. Camera Feed Layer & Permissions
- **Layering Order (Z-Index)**:
  1. `z-index: 1`: Camera feed (Full bleed, 100vw × 100vh, `object-fit: cover`).
  2. `z-index: 10`: Virtual table plane & 3D model render stage.
  3. `z-index: 20`: Customer UI chrome (header pills, category tabs, floating dish card, cart FAB).
  4. `z-index: 500`: Cart sheet backdrop & bottom drawer.
  5. `z-index: 600`: Order confirmation modal & error alerts.
- **Permission Flow**:
  - **Flutter Web**: Triggered on arrival via WebRTC `navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } })`. If permission is denied or device has no camera, TableLens smoothly transitions to **Studio 3D Backdrop Mode** (subtle radial gradient with ambient restaurant lighting) without blocking the menu or order flow.
  - **Flutter Android (Native Companion)**: Triggered upon opening AR Viewer using Android runtime permissions (`Manifest.permission.CAMERA`). If denied, falls back to Flutter Web view with 3D model on dark background.

---

### 2. 3D Model Placement & Manipulation
- **Default Position**: Lower-center of viewport (`top: 48%`, `left: 50%`, anchored by a soft contact shadow below). Leaves top 35% clear for camera context and bottom 30% clear for the floating dish card.
- **Auto-Rotation**: Rotates continuously at a slow, calming pace (**1.0 to 1.5 rpm**) around the vertical Y-axis. Pauses instantly when user touches the canvas.
- **Interactive Gestures**:
  - **Single-finger drag / mouse drag**: Orbits the model 360° horizontally with inertial momentum (friction coefficient 0.92).
  - **Two-finger pinch**: Scales model between **0.6×** (overview) and **1.8×** (macro detail inspection).
  - **Spring reset**: Double-tapping the 3D model resets scale to 1.0× and re-centers orientation.
- **Native AR Trigger ("View in Table AR")**:
  - Floating pill above model (`✨ View in Table AR`).
  - **Android**: Launches Google Scene Viewer via Android Intent (`intent://arvr.google.com/scene-viewer/1.0?file=...&mode=ar_preferred`).
  - **iOS Safari**: Triggers Apple AR Quick Look via native USDZ anchor link (`<a rel="ar" href="model.usdz">`).

---

### 3. Dish Information Card
- **Position**: Floating card pinned 24px above bottom viewport edge (with 16px horizontal margins).
- **Styling**: Frosted glass (`background: rgba(26, 26, 30, 0.78)`, `backdrop-filter: blur(20px)`, `border: 1px solid rgba(255, 255, 255, 0.12)`, `border-radius: 24px`).
- **Anatomy**:
  - **Row 1 (Header)**: Dietary pills (`● VEG` green / `● NON-VEG` red / `🌶️ SPICY`), Chef's recommendation tag, Dish Title (18px SF Pro Display Bold, white), Dish Price (`₹450` in primary orange accent).
  - **Row 2 (Description)**: 2-line clamped description (`font-size: 12px`, `color: #A0A0A8`). Tapping card expands to show allergen notices and full culinary ingredients.
  - **Row 3 (Footer Actions)**: Category pagination dots (`● ○ ○`), and primary "+ Add" button.

---

### 4. Swipe Navigation & Transitions
- **Gesture Detection**: Horizontal swipe gesture detected across viewport (`GestureDetector` / `PageView` in Flutter).
- **Threshold**: Drag distance > 40px or fling velocity > 300 dp/sec triggers adjacent dish transition.
- **Animation Choreography (220ms total duration)**:
  1. **Outgoing Dish**: 3D model scales down to 0.88×, tilts 15° along swipe vector, and translates offscreen with an ease-in curve.
  2. **Card Content**: Title, description, and price fade out (60ms) and slide in from opposing edge (160ms) via `AnimatedSwitcher`.
  3. **Incoming Dish**: Next 3D model translates in from edge, settles into center with a gentle spring bounce (`Curves.easeOutBack`), and resumes auto-rotation.
  4. **Pagination Dots**: Active indicator expands from 6px circle to 18px rounded pill via `AnimatedContainer`.

---

### 5. Category Tab Bar
- **Position**: Top header area, directly below Venue/Table pill badge.
- **Scroll Behavior**: Horizontal single-row scroll list with left/right fade masks.
- **Category Switch Action**:
  - Tapping a category chip (e.g. `[🍝 Mains]`) animates the chip to white/active.
  - Automatically scrolls the tapped chip into viewport center.
  - **Resets dish index to 0** (first dish in that category).
  - Smooth cross-fade to the first dish's 3D model.

---

### 6. Add to Cart Micro-Interactions
- **Affordance**: Primary `Add +` button on the bottom card.
- **Tap Feedback**:
  - Button text morphs to `✓ Added!` with green fill (`#10B981`) for 900ms.
  - Brief haptic tap feedback triggered on mobile (`HapticFeedback.lightImpact()`).
  - Floating Cart FAB in bottom-right triggers an elastic scale pulse (`1.0 -> 1.25 -> 1.0`).
  - Cart badge increments with an animated pop-in (`popIn` keyframe).
  - In-memory cart array is updated immediately.

---

### 7. Cart Summary & Bottom Sheet Flow
- **Floating Cart FAB**: Positioned at bottom-right (`bottom: 24px, right: 18px`). Circular white pill with black cart icon and high-contrast orange badge. Shows total item count (`∑ quantity`).
- **Sheet Trigger**: Tapping the FAB or persistent bottom ribbon opens the slide-up Cart Sheet.
- **Sheet Architecture**:
  - **Header**: Venue Name, Table #4 badge, close button (`✕`), and pull-down drag handle.
  - **Line Items List**:
    - Dish name & unit price.
    - Inline quantity stepper `[-] [Qty] [+]`. Decrementing to 0 prompts removal.
    - **Special Requests Field**: Compact input field per line item (e.g., *"No onions, dressing on side"*), committed to local memory.
  - **Summary Breakdown**:
    - Items Subtotal.
    - Restaurant Tax / GST (5% in INR).
    - Amount Due (Grand Total).

---

### 8. Send to Kitchen & Confirmation Flow
- **CTA Button**: Large full-width button `Send to Kitchen 🛎️` (`background: #FF5722`).
- **Submission Pipeline**:
  1. Freezes dish names and prices into `dish_name_snapshot` and `dish_price_snapshot` (as specified in T002 schema).
  2. Generates client-side order payload with target `venue_id` and `table_id`.
  3. Posts order to Supabase REST endpoint (`/rest/v1/orders`).
  4. Stores order UUID and line items into browser `localStorage` keyed by `${venue_id}_${table_number}` for rescan recovery.
  5. Clears active cart.
- **Confirmation Screen**:
  - Centered celebration modal (`🎉 Order Sent to Kitchen!`).
  - Displays Order Token (`#TL-402`), Table Number, and estimated kitchen prep time (15–20 minutes).
  - Secondary button: `Add More Dishes` (returns customer to menu without wiping session).

---

### 9. Error State Specifications

| Error Scenario | Visual Treatment | Recovery Affordance |
|---|---|---|
| **Camera Permission Denied** | Full-screen translucent overlay with `📷` icon and explanation text: *"TableLens uses your camera to place 3D dishes on your table."* | Button: *"Switch to 3D Studio Mode"*. Renders 3D GLB model on dark luxury restaurant backdrop with ambient floor lighting. Customer can order normally. |
| **Empty Category** | Friendly card: *"No dishes available in this category today."* | Suggestion buttons linking to adjacent categories with active dishes. |
| **3D Model Load Failure / Slow Network** | Shimmer skeleton loader followed by high-resolution Dish 2D Photo fallback. | Shows fallback photo with badge *"Photo View (3D unavailable)"*. |
| **Order Submit Network Glitch** | Toast/Banner: *"Unable to reach kitchen. Check your Wi-Fi/connection."* | Active retry button. Cart contents are preserved in memory and never lost. |

---

## 🛠️ Flutter Implementation Blueprint (Mapped to T006 / Codebase)

```
lib/
├── features/
│   └── ar_viewer/
│       ├── presentation/
│       │   ├── ar_viewer_screen.dart           // Main container & camera feed stack
│       │   ├── widgets/
│       │   │   ├── camera_feed_view.dart       // WebRTC / SceneView camera layer
│       │   │   ├── dish_3d_stage.dart          // model_viewer_plus Web / SceneView Android
│       │   │   ├── category_tab_bar.dart       // Horizontal category chip selector
│       │   │   ├── floating_dish_card.dart     // Frosted glass dish info card
│       │   │   ├── cart_bottom_sheet.dart      // Slide-up cart drawer with line items
│       │   │   ├── order_confirmation_dialog.dart
│       │   │   └── error_fallback_view.dart    // Studio 3D fallback mode
│       │   └── controller/
│       │       └── ar_viewer_controller.dart   // StateNotifier / Riverpod for cart & active dish
```

---

## ✅ Resolution Summary

- **Question Settled**: Complete UX specification, interaction physics, gesture thresholds, and visual architecture defined for the TableLens AR Viewer.
- **Prototype Delivered**: Fully working interactive prototype with live switching between 3 distinct variants at `prototypes/t005_ar_viewer/index.html`.
- **Blocks Cleared**: Unblocks frontend UI scaffolding for customer-facing AR menus.
