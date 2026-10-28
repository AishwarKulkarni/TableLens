---
id: T008
title: "Kitchen Dashboard spec — real-time order display"
type: grilling
status: open
assigned: -
blocked-by: [T004]
blocks: []
---

## Question

What does the Kitchen Dashboard look like and how does every interaction work, in enough detail to implement it?

After T004 resolves the Supabase Realtime subscription approach, design:

1. **Access**: How does kitchen staff open the dashboard? A fixed URL (`{slug}.tablelens.app/kitchen`) with a simple PIN or password (separate from the admin panel login), or same Supabase Auth credentials?

2. **Live order grid**: New Orders appear in real time. Layout options:
   - A vertical list (newest at top)
   - A Kanban-style card grid (grouped by status)
   Which is preferred for a kitchen setting?

3. **Order card anatomy**: For each Pending Order, the card shows:
   - Table number (large, prominent)
   - Time since order (e.g. "3 min ago")
   - Each Line Item: dish name, quantity, special request (if any)
   - "Mark Done" button

4. **Sound alert**: When a new Order arrives, a notification sound plays. Is this a simple browser `Audio` API beep, or does it need to be configurable per venue?

5. **"Mark Done" flow**: Tapping the button moves the Order to Done status (Supabase UPDATE). The card animates out. Does the kitchen staff see a confirmation prompt, or is it instant?

6. **History tab**: Shows all Done Orders for today (or a selected date). Filterable by table?

7. **Screen design constraints**: This screen may run on a tablet mounted in the kitchen. Text should be large, readable at a distance. Dark mode preferred?

Produce: annotated mockup screens + written interaction spec.
