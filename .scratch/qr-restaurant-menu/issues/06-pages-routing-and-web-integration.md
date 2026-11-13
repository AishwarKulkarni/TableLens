# Issue 06: Pages, Routing & Web URL Binding
Status: resolved

## Description
Assemble the final `MenuPage` integrating Cubits, URL table extraction (handling `?table=14` and `/table/14`), missing table dialog prompt, and wire up `main.dart` with providers and theme.

## Acceptance Criteria
- URL query parameter automatically binds Table Session.
- Missing table prompts graceful input dialog.
- Complete user flow works from browsing to adding to cart to dispatching orders and calling the waiter.
- Clean compilation on Flutter Web with zero analyzer errors.
