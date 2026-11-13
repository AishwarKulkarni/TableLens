# Specification: QR Code Restaurant Menu & Table Ordering Web App

## 1. Overview
A mobile-first, responsive Flutter Web application allowing in-restaurant diners to scan a table QR code and instantly browse, customize, and order dishes for their table without app installation or login.

Design reference: "Kitchen 14" (Salmiya, Hawali, Kuwait), featuring dual mobile/desktop adaptive layouts, category tabs (Vegan, Fast food, Pasta, Pizza, Desserts), food cards with price ("KD 3.000"), info modal, and in-context cart.

## 2. Architecture & Patterns
- **UI Structure**: Strict Atomic Design (`atoms/`, `molecules/`, `organisms/`, `templates/`, `pages/`).
- **Layers**:
  - `lib/domain/`: Pure domain entities (`RestaurantProfile`, `MenuItem`, `MenuCategory`, `CartItem`, `TableOrder`, `ServiceRequest`).
  - `lib/data/`: Mock data fixtures, repository implementations, local storage cache.
  - `lib/application/`: `flutter_bloc` Cubits (`TableSessionCubit`, `MenuCubit`, `CartCubit`, `OrderCubit`).
  - `lib/ui/`: Atomic design components.
- **Routing**: `PathUrlStrategy` (clean URLs without `#`), query parameter extraction (`?table=14` or `/table/14`).
- **Persistence**: Table-scoped cart cache via `shared_preferences` / web `localStorage`.
- **Pricing**: All-inclusive pricing model (Subtotal == Total).

## 3. Key Features
1. **Zero-Friction Table Session**: Instant table resolution via URL. View-only fallback with table prompt for direct visitors.
2. **Interactive Menu Grid**: Instant category filtering, sticky search filter, responsive 2-column (mobile) to 4-column (desktop) layout.
3. **Dish Details**: High-res imagery, ingredients, dietary badges, and Special Instructions text field.
4. **Adaptive Cart**: Modal bottom sheet on mobile, slide-over drawer on desktop. Quantity adjustments (+/-) and item removal.
5. **Multi-Round Table Ordering**: Order dispatch with simulated latency, live status feedback ("Dispatched", "In Preparation"), and persistent Table Order History.
6. **Service Requests**: "Call Waiter / Request Check" trigger with instant feedback.

