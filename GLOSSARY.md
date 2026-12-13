# Restaurant Menu

Digital QR-code-driven dining menu and table ordering web application for in-restaurant guests.

## Language

**Table Session**:
The dining context bound to a physical table number at the active restaurant tenant. Multiple dining companions scanning the same table QR code share this session, viewing and appending to the table's active orders.
_Avoid_: Guest session, Seat, Room

**Menu Category**:
A grouping of Menu Items, such as pasta, beverages, or desserts.
_Avoid_: Section, Group, Department

**Menu Item**:
A distinct culinary dish or beverage available for ordering, featuring pricing, description, dietary badges, and optional modifiers.
_Avoid_: Product, Food, Article

**Dish Feed**:
The guest's visual browsing view of the restaurant's Menu Items, including every Menu Item by default.

**Menu Booklet**:
The guest's view of the full restaurant menu, organized by Menu Category in the style of a printed menu.

**Favorite Item**:
A guest-shortlisted Menu Item bookmarked in client state during an active Table Session.
_Avoid_: Bookmark, Wishlist, Saved dish, Like

**Cart**:
The local collection of selected menu items, quantities, and special instructions accumulated at a table prior to placing an order.
_Avoid_: Tray, Basket, Bag, Bucket, Meal

**Special Instruction**:
A guest-specified preparation note or dietary remark attached to a specific menu item in the cart.
_Avoid_: Customization, Comment, Note

**Table Order**:
A confirmed dispatch of cart items sent to the restaurant staff or kitchen display system for a specific table session.
_Avoid_: Purchase, Transaction, Ticket, Invoice

**Order Item**:
A confirmed line entry of a Menu Item within a Table Order, capturing quantity, unit price at dispatch, and special instructions.
_Avoid_: Line item, Dish entry, Cart item

**Order Status**:
The operational state of a Table Order reflecting its progression (Dispatched, In Preparation, Served, or Paid/Settled).
_Avoid_: State, Progress, Condition

**Table Order History**:
The chronological record of all Table Orders submitted during an active Table Session.
_Avoid_: Past orders, Receipts, Previous orders

**Tenant**:
The commercial client account in the SaaS platform that owns and operates dining locations.
_Avoid_: Client, Customer, Vendor, Organization

**Restaurant Profile**:
The configuration entity defining a restaurant's identity, branding assets, location, and currency formatting rules.
_Avoid_: Store config, Restaurant settings, Metadata

**Service Request**:
A digital signal dispatched by a guest during an active Table Session to summon waitstaff or request the physical check.
_Avoid_: Call, Waiter ping, Alert, Check request

