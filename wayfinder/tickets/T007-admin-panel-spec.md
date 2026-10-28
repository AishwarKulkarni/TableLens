---
id: T007
title: "Admin Panel spec — menu management, tables, QR generation"
type: grilling
status: open
assigned: -
blocked-by: [T002, T003]
blocks: [T010]
---

## Question

What does the Admin Panel look like and how does every feature work, in enough detail to implement it?

Resolve:

1. **Auth flow**: Admin Panel entry is at a fixed URL (to be decided in T003). Venue Owner logs in with email + password (Supabase Auth). What does the login screen look like? Is there a "forgot password" flow in v1?

2. **Dashboard overview**: After login, what does the home screen show? (Quick stats: number of tables, today's order count, pending orders count?)

3. **Menu management**:
   - List of Categories with drag-to-reorder
   - Within each Category: list of Dishes with drag-to-reorder
   - Add/Edit Dish form: name, description, price, availability toggle, photo upload, GLB upload
   - What validation rules apply? (max price digits, max description length, max file size for GLB)
   - When a Dish is marked unavailable, is it hidden from the AR Viewer or shown greyed-out?

4. **Table management**:
   - List of Tables with their numbers and a status indicator
   - "Add Table" adds a new Table with auto-incremented number
   - "Download QR" generates a printable PNG for that Table's URL
   - Can Tables be deleted? What happens to historical orders for that table?

5. **Order history**: A read-only list of past Orders filterable by date and table. Does it export to CSV in v1?

6. **Venue settings**: Name, logo upload, theme colour picker (primary colour for the AR Viewer UI). Is the Venue Slug shown (read-only)?

Produce: annotated mockup screens + written spec per feature.
