---
id: T008
title: "Kitchen Dashboard spec — real-time order display"
type: grilling
status: done
assigned: -
blocked-by: [T004]
blocks: []
---

# T008: Kitchen Dashboard Spec — Real-Time Order Display

<!-- label: wayfinder:ticket:T008 -->

## Executive Summary

The **TableLens Kitchen Dashboard** is the mission-critical prep-line interface used by chefs and kitchen expediter staff. Running in a browser on counter-top or wall-mounted tablets (as well as kitchen PC monitors), the dashboard provides instantaneous, sub-second visibility into customer orders submitted from table QR code AR sessions.

Built with **Flutter Web**, the dashboard leverages **Supabase Realtime (WebSocket)** for instantaneous ticket delivery, Web Audio API for synthetic audio alerting, Screen Wake Lock API to prevent tablet screens from dimming during service, and a high-contrast dark theme engineered specifically for commercial kitchen environments.

This specification details the complete interface layouts, responsive grid behaviors, card anatomy, ticket state lifecycle, audio synthesis, multi-device concurrency, error resilience, and edge case recovery.

---

## 📐 Screen Layout & Information Architecture

The Kitchen Dashboard lives at the top-level route `/kitchen` and operates under a full-screen, high-contrast dark palette (`#0F172A` Slate background).

### 1. Main Kitchen Display (Active Orders Grid)

```
+----------------------------------------------------------------------------------------------------------------------------------+
| TABLELENS KITCHEN  [● LIVE] [18:24:12] | Trattoria Bella               [🔊 Sound On] [⛶ Fullscreen] [📜 History (28)] [⚙️ Admin ↗] |
+----------------------------------------------------------------------------------------------------------------------------------+
|                                                                                                                                  |
|  +-----------------------------+  +-----------------------------+  +-----------------------------+  +-----------------------------+  |
|  | TABLE 4          ⏱️ 03:15    |  | TABLE 12         ⏱️ 11:42   |  | TABLE 2          ⏱️ 24:10   |  | TABLE 7          ⏱️ 01:20    |  |
|  | #8f2a               (Normal)|  | #c410            (Warning)  |  | #7e99           (CRITICAL)  |  | #1a04               (Normal)|  |
|  +-----------------------------+  +-----------------------------+  +-----------------------------+  +-----------------------------+  |
|  | [ 2x ] Margherita Pizza     |  | [ 1x ] Penne All'Arrabbiata |  | [ 1x ] Truffle Risotto     |  | [ 1x ] Tiramisu             |  |
|  | [ 1x ] Caesar Salad         |  |        (Extra Spicy)        |  | [ 2x ] Sparkling Water      |  | [ 2x ] Espresso Double      |  |
|  |                             |  | [ 1x ] Garlic Bread         |  |                             |  |                             |  |
|  | ⚠️ "Extra parmesan, dressing|  |                             |  | ⚠️ "Allergy: Nut-free table"|  |                             |  |
|  |    on the side"             |  |                             |  |                             |  |                             |  |
|  +-----------------------------+  +-----------------------------+  +-----------------------------+  +-----------------------------+  |
|  | [      MARK DONE  ✓      ]  |  | [      MARK DONE  ✓      ]  |  | [      MARK DONE  ✓      ]  |  | [      MARK DONE  ✓      ]  |  |
|  +-----------------------------+  +-----------------------------+  +-----------------------------+  +-----------------------------+  |
|                                                                                                                                  |
+----------------------------------------------------------------------------------------------------------------------------------+
| (Floating Undo Banner: "Table 4 marked done. [ UNDO (5s) ]")                                                                     |
+----------------------------------------------------------------------------------------------------------------------------------+
```

### 2. "Start Shift" Autoplay Audio Unlock Modal

Because modern mobile and desktop browsers block audio autoplay without a direct user interaction, opening `/kitchen` presents a non-blocking modal if the audio context is uninitialized:

```
+-------------------------------------------------------------+
|                                                             |
|                 +-------------------------+                 |
|                 |    👨‍🍳 TABLELENS KITCHEN  |                 |
|                 |                         |                 |
|                 |     Ready for service?  |                 |
|                 |                         |                 |
|                 | Tap below to enable live|                 |
|                 | sound alerts and lock   |                 |
|                 | screen display on.      |                 |
|                 |                         |                 |
|                 |  [  START SHIFT  🔊  ]  |                 |
|                 +-------------------------+                 |
|                                                             |
+-------------------------------------------------------------+
```

### 3. All Caught Up / Empty State

When there are zero pending orders, the screen provides a calming, functional state confirming that connectivity is healthy:

```
+----------------------------------------------------------------------------------------------------------------------------------+
| TABLELENS KITCHEN  [● LIVE] [18:24:12] | Trattoria Bella               [🔊 Sound On] [⛶ Fullscreen] [📜 History (28)] [⚙️ Admin ↗] |
+----------------------------------------------------------------------------------------------------------------------------------+
|                                                                                                                                  |
|                                                    🎉                                                                            |
|                                           ALL ORDERS SERVED!                                                                     |
|                                    Kitchen is completely caught up.                                                              |
|                                                                                                                                  |
|                                                18:24:12                                                                          |
|                                      Wednesday, October 28, 2026                                                                 |
|                                                                                                                                  |
|                                     ● Connected & listening for orders                                                           |
|                                                                                                                                  |
+----------------------------------------------------------------------------------------------------------------------------------+
```

### 4. Slide-Over History Drawer (Recall Completed Orders)

Tapping `[📜 History (N)]` slides a 440px side drawer over the right viewport without obscuring the active cooking grid:

```
+-------------------------------------------------------+----------------------------------------------+
| TABLELENS KITCHEN (Active Grid Dimmed in Background)  | COMPLETED ORDERS (TODAY)                 [✕] |
|                                                       +----------------------------------------------+
|                                                       | 28 orders completed today                    |
|                                                       +----------------------------------------------+
|                                                       | TABLE 4                          18:20 (4m)  |
|                                                       | 2x Margherita, 1x Caesar Salad               |
|                                                       | [ ↩️ RECALL TO ACTIVE ]                      |
|                                                       +----------------------------------------------+
|                                                       | TABLE 9                         18:05 (19m)  |
|                                                       | 1x Lasagna Bolognese, 1x Coke Zero           |
|                                                       | [ ↩️ RECALL TO ACTIVE ]                      |
|                                                       +----------------------------------------------+
|                                                       | TABLE 1                         17:48 (36m)  |
|                                                       | 3x Crispy Calamari                           |
|                                                       | [ ↩️ RECALL TO ACTIVE ]                      |
+-------------------------------------------------------+----------------------------------------------+
```

---

## 📱 Responsive Grid Breakpoints

The order grid auto-fits columns according to viewport width to support various screen factors:

| Screen Width | Target Hardware | Columns | Card Layout & Spacing |
|---|---|---|---|
| `< 768px` | Mobile phone (Manager pocket check) | **1 column** | Full-width cards, 12px margin. |
| `768px – 1199px` | 10"–11" Landscape Tablets (iPad 10.2", Galaxy Tab A9) | **2 columns** | 16px gap, min card width 340px. |
| `1200px – 1799px` | 13"–15" Large Tablets / POS Terminals / 1080p Monitor | **3 columns** | 20px gap, min card width 360px. |
| `≥ 1800px` | 24"+ Ultrawide / 4K Kitchen Wall Displays | **4–5 columns** | 24px gap, max card width 420px. |

---

## 🎫 Order Card Anatomy & Visual Specifications

Each active ticket is rendered as a discrete, self-contained card surface with high-contrast text and distinct urgency states.

```
+-----------------------------------------------------------+
| [ TABLE 4 ]                             ⏱️ 08:34 (Normal) |  <- Header: Table badge (left), live timer (right)
| #8f2a1b · 2 items                                18:16:04 |  <- Subtitle: Short order hash + submit timestamp
+-----------------------------------------------------------+
|                                                           |
|  [ 2x ]  Margherita Pizza                                 |  <- Line item: quantity pill + dish name snapshot
|          (Tap to strike through when plated)              |
|                                                           |
|  [ 1x ]  Caesar Salad                                     |
|                                                           |
|  +-----------------------------------------------------+  |
|  | ⚠️ SPECIAL REQUEST:                                 |  |  <- High-contrast amber callout box
|  | "Extra crispy crust, dressing on the side"          |  |
|  +-----------------------------------------------------+  |
|                                                           |
+-----------------------------------------------------------+
| [                   MARK DONE   ✓                         ] |  <- Full-width bump button (Min height 56px)
+-----------------------------------------------------------+
```

### 1. Urgency Color Progression

A background periodic ticker (ticking every 1 second) updates each card's elapsed wait duration (`NOW() - submitted_at`) and dynamically shifts its color theme:

| Stage | Duration | Border & Accent Color | Background Surface | Visual Indicator |
|---|---|---|---|---|
| **Normal** | `0:00 – 09:59` | Emerald Green (`#10B981`) | Slate Dark (`#1E293B`) | Steady green timer badge. |
| **Warning** | `10:00 – 19:59` | Vibrant Amber (`#F59E0B`) | Dark Slate (`#242C3D`) | Amber highlight on header & timer. |
| **Critical** | `≥ 20:00` | Crimson Red (`#EF4444`) | Deep Crimson Tint (`#38181C`) | Pulsing red header badge + red glowing border. |

### 2. Line Item Interactive Checklist (Prep-Tracking)

- Each dish row inside the card contains:
  - **Quantity Badge**: High-contrast pill container (e.g. `[ 2x ]`, bold 16px white on `#334155` slate background).
  - **Dish Name Snapshot**: Rendered from `line_items.dish_name_snapshot` (ensures exact name as ordered even if menu is edited mid-shift).
- **Interactive Strikethrough**:
  - Cooks tap a dish row once it has been plated or cooked.
  - Tapping toggles a strikethrough line and dims the row opacity to `50%` with a green checkmark `✓`.
  - **State Scope**: Held in **in-memory local component state** on the tablet. It requires zero network latency and does not mutate the database, preventing unnecessary DB traffic while giving line cooks an immediate tactile checklist.

### 3. Special Requests Callout Box

- If any line item has a non-null `special_request` string, it is rendered in an unmistakable high-visibility banner:
  - Background: `#451A03` (Dark Amber tint).
  - Border: 2px solid `#F59E0B` (Amber).
  - Text: High-contrast white `#FEF3C7` with warning symbol `⚠️`.
  - Prevents critical allergies or customer customizations from being overlooked.

---

## ⚡ Bump Interaction, Multi-Device Sync & Safety

### 1. Bump Flow ("Mark Done")

1. **Tap**: Line cook or expediter taps the large `[ MARK DONE ✓ ]` button at the bottom of the card (minimum touch target height 56px for easy touch with greasy fingers).
2. **Optimistic Dismissal**: The card immediately triggers a 200ms ease-out shrink-and-fade animation and is removed from the active screen array.
3. **Database Mutation**:
   ```sql
   UPDATE public.orders
   SET status = 'done', completed_at = NOW()
   WHERE id = :order_id AND venue_id = :venue_id;
   ```
4. **Floating Undo Banner**:
   - A floating snackbar appears at the bottom-center of the screen:
     `"Table 4 marked done. [ UNDO (5s) ]"`
   - A 5-second linear progress bar shrinks across the banner.
   - If **"UNDO"** is tapped before expiry:
     ```sql
     UPDATE public.orders
     SET status = 'pending', completed_at = NULL
     WHERE id = :order_id AND venue_id = :venue_id;
     ```
     The card re-animates into its exact FIFO position in the active grid.

### 2. Multi-Device Realtime Concurrency

Commercial kitchens often operate multiple screens (e.g. Expediter station, Grill line, Salad/Cold station):

- When **Tablet A** marks an order done, Supabase Realtime pushes an `UPDATE` payload across WebSocket channel `kitchen-orders-${venueId}`:
  ```json
  {
    "eventType": "UPDATE",
    "new": { "id": "8f2a...", "status": "done", "table_number": 4, "completed_at": "..." },
    "old": { "id": "8f2a..." }
  }
  ```
- **Tablet B** receives the payload:
  1. Identifies the matching card in its active state.
  2. Plays a subtle 150ms slide-away transition.
  3. Displays a brief, non-blocking toast at the top of the screen: *"Table 4 marked done"*.
  4. Removes the card completely without requiring a page refresh.

### 3. Recall from History

If an order was bumped by mistake and the 5-second undo timer has elapsed:
1. Staff taps `[📜 History]` in the top bar.
2. Locates the order (listed with table number, completion timestamp, and item summary).
3. Taps `[ ↩️ RECALL TO ACTIVE ]`.
4. Executes:
   ```sql
   UPDATE public.orders
   SET status = 'pending', completed_at = NULL
   WHERE id = :order_id;
   ```
5. Realtime broadcasts the `UPDATE` back to all connected kitchen tablets, re-inserting the ticket into the live active grid at its original chronological position based on `submitted_at`.

---

## 🔊 Audio Alert System & Web Audio API

To guarantee reliability without external MP3 asset downloads, 404 network errors, or audio codec decoding failures on low-end Android tablets, the Kitchen Dashboard synthesizes chimes directly using the **Web Audio API** (`AudioContext`).

### 1. Synthetic Chime Specifications

- **Tone Structure**: 2-tone harmonic chime (A5 `880 Hz` → D6 `1174.66 Hz`).
- **Waveform**: Sine wave (`OscillatorType.sine`) with smooth exponential volume ramp down to prevent audio clicking.
- **Duration**: 400ms total (Tone 1: 150ms, Tone 2: 250ms).
- **Trigger**: Fired once on each incoming `PostgresChangeEvent.insert` event.

### 2. Dart Web Audio Implementation Reference

```dart
import 'dart:html' as html;

class KitchenAudioService {
  html.AudioContext? _audioContext;
  bool _isMuted = false;

  bool get isMuted => _isMuted;

  void unlockAudio() {
    _audioContext ??= html.AudioContext();
    if (_audioContext!.state == 'suspended') {
      _audioContext!.resume();
    }
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    html.window.localStorage['tablelens_kitchen_muted'] = _isMuted.toString();
  }

  void playOrderAlert() {
    if (_isMuted || _audioContext == null) return;
    if (_audioContext!.state == 'suspended') {
      _audioContext!.resume();
    }

    final now = _audioContext!.currentTime!;

    // Note 1: 880 Hz (A5)
    _playTone(880.0, now, 0.15);

    // Note 2: 1174.66 Hz (D6)
    _playTone(1174.66, now + 0.12, 0.25);
  }

  void _playTone(double freq, double startTime, double duration) {
    final osc = _audioContext!.createOscillator();
    final gain = _audioContext!.createGain();

    osc.type = 'sine';
    osc.frequency!.value = freq;

    // Smooth envelope attack and decay
    gain.gain!.setValueAtTime(0.0, startTime);
    gain.gain!.linearRampToValueAtTime(0.4, startTime + 0.02);
    gain.gain!.exponentialRampToValueAtTime(0.001, startTime + duration);

    osc.connect(gain);
    gain.connect(_audioContext!.destination);

    osc.start(startTime);
    osc.stop(startTime + duration);
  }
}
```

### 3. Audio Controls in Top Bar

- **Sound Indicator Pill**: Tapping the top bar button toggles between `[ 🔊 Sound On ]` and `[ 🔇 Muted ]`.
- **Test Sound Button**: A subtle link in settings / top-bar dropdown allows kitchen staff to test speaker volume before dinner service.

---

## 🖥️ Kitchen Hardware Ergonomics

Commercial kitchen displays face challenging physical constraints: ambient heat, steam, greasy fingers, bright fluorescent lighting, and distant viewing angles.

### 1. Screen Wake Lock API

Kitchen tablets mounted on walls or stainless steel prep counters must never go to sleep or lock during service hours:
- On `Start Shift` or initial page mount, TableLens invokes the Screen Wake Lock API:
  ```dart
  if (html.window.navigator.wakeLock != null) {
    html.window.navigator.wakeLock.request('screen').then((lock) {
      // Screen wake lock acquired successfully
    });
  }
  ```
- Handles `visibilitychange` events: If staff switches browser tabs and returns, the lock is automatically re-acquired.

### 2. Fullscreen Toggle Button

- The top application bar includes a `[ ⛶ Fullscreen ]` button.
- Invokes `html.document.documentElement?.requestFullscreen()` to conceal browser tabs, URL bars, and system navigation bars, turning any ordinary tablet into a dedicated POS/KDS display.

### 3. Typography & Contrast Hierarchy

- Base background: `#0F172A` (Tailwind Slate-900).
- Card surface: `#1E293B` (Tailwind Slate-800).
- Table number header: **Bold 24px–28px**, high-contrast white `#F8FAFC`.
- Line item dish names: **Bold 18px**, off-white `#E2E8F0`.
- Quantity pill: **Bold 16px**, white on Slate-700 pill.
- Minimum font size on the entire display is **14px**; all primary ticket data is comfortably legible from 4–6 feet away.

---

## 🔄 Realtime Subscription & Network Resilience

Following the architecture validated in **T004**, the Kitchen Dashboard pairs Supabase Realtime channels with aggressive local caching and offline fallback.

### 1. Subscription Lifecycle

```
[ Dashboard Initialize ]
         │
         ├─► 1. Preload Table Mappings (REST: tables where venue_id = :id)
         │
         ├─► 2. Hydrate Pending Orders & Line Items (REST: orders + line_items)
         │
         └─► 3. Open Realtime Channel: supabase.channel('kitchen-orders-${venueId}')
                     │
                     ├─► onPostgresChanges(INSERT, table: 'orders')
                     │         ├─ Fetch line_items via indexed REST call
                     │         ├─ Play synthetic Web Audio chime
                     │         └─ Insert into active array (FIFO sort)
                     │
                     └─► onPostgresChanges(UPDATE, table: 'orders')
                               ├─ If status == 'done' -> Eject card with transition
                               └─ If status == 'pending' -> Re-insert (Recall)
```

### 2. Connection Health Pill & Fallback Polling

In the top bar, a live status pill provides immediate connectivity status:

- **Connected**: `[ ● LIVE ]` (Emerald green dot, static).
- **Connecting / Degraded**: `[ ⚠️ RECONNECTING (POLLING MODE) ]` (Amber pulsating dot).

**Resilience Matrix**:
1. **Auto-Reconnection**: Handled natively by `supabase_flutter: ^2.8+` with exponential backoff on WebSocket interruption.
2. **Disconnected Polling Fallback**: If the WebSocket drops for `> 15 seconds`, a background timer polls `GET /orders?venue_id=eq.{id}&status=eq.pending` every 15 seconds until the socket heals.
3. **Silent 60-Second Reconciliation**: Even during healthy WebSocket connectivity, a silent REST query runs once every 60 seconds to detect any edge-case dropped frames.
4. **Manual Refresh**: Kitchen staff can tap the top bar refresh icon at any time to force an instant reconciliation.

---

## 🗄️ Database Queries & Transactions

### 1. Initial Dashboard Hydration Query

```sql
SELECT 
  id,
  table_id,
  table_number,
  status,
  submitted_at,
  line_items (
    id,
    dish_id,
    dish_name_snapshot,
    dish_price_snapshot,
    quantity,
    special_request
  )
FROM public.orders
WHERE venue_id = :venue_id
  AND status = 'pending'
ORDER BY submitted_at ASC;
```

### 2. Fetch Line Items on Realtime INSERT

When an `INSERT` event fires on `orders`, the payload contains order header data. The dashboard executes a targeted query to fetch the line items:

```sql
SELECT 
  id,
  dish_id,
  dish_name_snapshot,
  dish_price_snapshot,
  quantity,
  special_request
FROM public.line_items
WHERE order_id = :new_order_id;
```

### 3. Bump Order Mutation

```sql
UPDATE public.orders
SET 
  status = 'done',
  completed_at = NOW()
WHERE id = :order_id
  AND venue_id = :venue_id;
```

### 4. Fetch Completed Orders for History Drawer

```sql
SELECT 
  id,
  table_number,
  submitted_at,
  completed_at,
  line_items (
    dish_name_snapshot,
    quantity
  )
FROM public.orders
WHERE venue_id = :venue_id
  AND status = 'done'
  AND completed_at >= CURRENT_DATE
ORDER BY completed_at DESC
LIMIT 50;
```

---

## 🧪 Acceptance Criteria & Verification Checklist

- [ ] **Access & Auth Guard**:
  - [ ] Navigating to `/kitchen` while unauthenticated redirects to `/login?redirect=/kitchen`.
  - [ ] Navigating to `/kitchen` as an authenticated owner loads the venue's active dashboard.
  - [ ] Persists across page refresh and browser restarts via cached Supabase JWT.
- [ ] **Realtime Ingestion & Ordering**:
  - [ ] Submitting a new order in AR Viewer displays the ticket card in `< 500 ms`.
  - [ ] Orders are arranged strictly in FIFO order (oldest submitted order top-left).
  - [ ] Submitting multiple orders from the same table creates discrete ticket cards with independent timestamps and bump buttons.
- [ ] **Audio & Gestures**:
  - [ ] Initial visit prompts with the "Start Shift" modal to unlock the Web Audio API.
  - [ ] New orders emit a two-tone synthesized chime (880 Hz → 1175 Hz).
  - [ ] Tapping the top-bar Sound toggle mutes alerts and persists mute state to `localStorage`.
- [ ] **Card Ergonomics & Urgency**:
  - [ ] Timer counts up in real-time (`MM:SS` format).
  - [ ] Card border and badge smoothly transition from Green (<10m) to Amber (10–20m) to pulsing Red (>20m).
  - [ ] Tapping a line item strikes through the text and dims the row (in-memory local state).
  - [ ] Special requests are highlighted in a prominent high-contrast amber box with warning icon.
- [ ] **Bump Flow & Multi-Tablet Sync**:
  - [ ] Tapping "MARK DONE" animates the card away in 200ms and updates status in Supabase.
  - [ ] Floating "Undo" banner appears for 5 seconds; tapping it restores the order to the live grid.
  - [ ] Marking an order done on Tablet A dismisses the card on Tablet B automatically via Realtime `UPDATE`.
- [ ] **History & Recall**:
  - [ ] Tapping "History" opens the slide-over drawer showing today's completed orders.
  - [ ] Tapping "Recall to Active" sets `status = 'pending'`, re-inserting the ticket into the live active grid.
- [ ] **Hardware & Display**:
  - [ ] Dark slate palette (`#0F172A`) active with high contrast typography legible from 4+ feet.
  - [ ] Screen Wake Lock is requested on start shift and maintained during service.
  - [ ] Tapping "Fullscreen" expands the dashboard to fill the entire monitor/tablet screen.
- [ ] **Empty State & Resilience**:
  - [ ] When 0 orders are pending, displays "All orders served! 🎉" with digital clock and connection pill.
  - [ ] Disconnecting Wi-Fi updates status indicator to amber `RECONNECTING...` and activates 15-second REST polling fallback without freezing the UI.
