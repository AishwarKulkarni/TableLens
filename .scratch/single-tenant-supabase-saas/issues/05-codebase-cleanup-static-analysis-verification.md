# 05: Codebase Cleanup, Static Analysis & End-to-End Verification

**What to build:** Complete the cleanup and end-to-end verification of the single-tenant SaaS platform. Remove all lingering references to mock fixtures, demo switchers, or dead configuration branches. Verify that `dart analyze` passes with 0 warnings/errors, and that the entire Flutter test suite passes green without any dependency on mock fixtures in `lib/`.

**Blocked by:** 04: Live Realtime Service Requests & Bill Settlements

**Status:** done

- [x] Verify that no references to `kitchen14_fixture.dart`, `sakura_bistro_fixture.dart`, or `USE_MOCK_DATA` remain anywhere in the project
- [x] Run `dart analyze` across the entire workspace and resolve any lint warnings or type mismatches
- [x] Update and run all unit, cubit, and widget tests under `test/` ensuring 100% green pass
- [x] Verify clean app startup in browser/device preview mode against the Supabase configuration (verified live against Supabase with `.env`)
