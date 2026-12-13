# 04: Structured Dish Modifiers (Spice & Portion Options)

**What to build:** Guests inspecting a `Menu Item` in the dish detail modal can choose structured modifiers (such as spice level or portion size), see live price adjustments reflected in their `Cart` and `Order Item` breakdown (validated by server-side pricing), and send those modifier selections to the kitchen alongside `Special Instruction` notes.

**Blocked by:** 03: Server-Side Order Pricing & Hardened RLS

**Status:** ready-for-agent

- [ ] Menu schema and DTOs represent structured modifier groups and options (with optional price delta and single/multi-select rules) for each `Menu Item`, seeded for signature Indian dishes
- [ ] Dish detail modal renders selectable modifier chips/options, enforces required selections, and updates the displayed total price before adding to `Cart`
- [ ] Distinct modifier combinations for the same `Menu Item` are kept as separate `Cart` entries and persisted cleanly across browser reloads
- [ ] Submitting a `Table Order` persists selected modifiers on each `Order Item`, includes their price deltas in server-computed totals, and displays them in the order summary and kitchen view
- [ ] Modifier selection, price calculation, persistence, and order serialization are verified with unit and widget tests
