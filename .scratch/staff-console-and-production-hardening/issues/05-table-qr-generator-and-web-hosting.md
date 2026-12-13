# 05: Table QR Code Generator & Production Web Hosting Setup

**What to build:** Restaurant operators can generate, preview, and print/download QR codes for tables `1..N` inside the staff console pointing directly to table-first URLs, paired with production web SPA rewrite configuration so deep links like `/table/5` and `/staff` load cleanly on direct browser visits.

**Blocked by:** 01: Staff Authentication & Kitchen Order Queue

**Status:** ready-for-agent

- [ ] Staff console includes a Table QR tool where operators enter a base deployment URL and table range (or specific table labels) to preview scannable QR cards branded with the `Restaurant Profile`
- [ ] Operators can download or print a clean table QR sheet whose encoded URLs resolve directly to the corresponding `Table Session`
- [ ] Production web hosting rewrite configuration routes unknown non-asset paths (such as `/table/5` and `/staff`) to the web app entrypoint so direct URL visits and page reloads succeed without 404 errors
- [ ] Documented production web build and environment configuration steps verify clean release compilation with environment variables
- [ ] QR URL generation, deep-link routing for guest and staff paths, and widget rendering are verified by tests
