# Guest menu navigation

[ADR 0013](0013-dish-feed-and-menu-booklet.md) revises the Menu entry point and the mobile browsing layout.

We made Menu, Orders, Cart, and Service permanent navigation destinations on the guest menu, with the Table Session control in the restaurant header. This supersedes the navigation arrangement in ADR 0007 and retains the mobile dish carousel and modal presentation.

Table selection is usually resolved by a QR link or needed once before ordering. Giving that action a permanent navigation slot made an active Table Order harder to find after a guest dismissed the dispatch confirmation. The four destinations now give diners a direct path to current orders and Service Requests. Keeping the Menu underneath the sheets preserves browsing context and avoids introducing a separate route for each action.
