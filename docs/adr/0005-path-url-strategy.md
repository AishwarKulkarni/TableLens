# Path URL Strategy for Web

We decided to use Flutter Web's `usePathUrlStrategy()` to strip the `#` hash fragment from URLs. This produces clean paths (e.g. `/table/14` or `?table=14`), improves readability on physical QR codes, and prevents hash-routing issues across mobile camera and QR scanner applications.

