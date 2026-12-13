# Dish Feed and Menu Booklet

The guest menu supports two ways to browse the same catalog. The Dish Feed opens after a table QR scan and presents one Menu Item at a time for visual discovery. The Menu Booklet gives guests a direct path to a Menu Category and lets them compare several items and prices at a glance.

The Dish Feed starts with the first Menu Item and includes every Menu Item by default, following the same category and item order as the Menu Booklet. Each vertical swipe snaps to the next or previous item. On desktop, the feed is centered and also supports mouse wheel and keyboard navigation. A missing or broken photo gets a text-led card with the item's name, price, and description.

A floating **Menu** button opens the Menu Booklet at its contents list. Guests can jump to a category and scroll through the booklet, which is styled like a printed restaurant menu. Closing it restores the Menu Item that was visible in the feed. The feed's **View & order** action and tappable booklet entries open the same item details, including any modifiers, and use the same Cart.

This decision replaces the horizontal carousel in [ADR 0007](0007-horizontal-card-carousel-and-modal-navigation.md) and revises the Menu entry point in [ADR 0012](0012-guest-menu-navigation.md). **Orders**, **Service**, and **Cart** remain directly accessible from the guest navigation.
