---
id: T013
title: "Venue owner authentication & onboarding flow"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T012]
blocks: [T014, T015, T016, T021]
---

# T013: Venue Owner Authentication & Onboarding Flow

<!-- label: wayfinder:ticket:T013 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Venue owner authentication (`/login`) via email and password, and the streamlined onboarding flow (`/onboarding`). When a new venue owner signs up, their profile has `venue_id == null`. The onboarding flow prompts for the Venue Name and desired Venue Slug, validates the slug format (`chk_venue_slug_format`), creates the `venues` record, links `profiles.venue_id`, and redirects into the Admin Panel dashboard.

**Blocked by:** [T012](T012-core-shell-routing-gateway.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] `/login` screen with email and password inputs, validation, and submission handlers connected via `AuthVenueService`.
- [ ] Route guard intercepts authenticated users whose `profiles.venue_id` is null and redirects to `/onboarding`.
- [ ] `/onboarding` screen presents Venue Name input and Venue Slug input with live lowercase-hyphenated sanitization and slug format validation (`^[a-z0-9]+(?:-[a-z0-9]+)*$`).
- [ ] Submitting onboarding calls the venue provisioning gateway method to insert `venues` and update `profiles.venue_id`.
- [ ] Onboarding success redirects the owner directly to `/admin` dashboard.
- [ ] Admin shell top bar displays current Venue Name and a Logout button that terminates the session and redirects to `/login`.
- [ ] Integration tests verify:
  - Valid login routes to `/admin` if venue exists.
  - Login without venue redirects to `/onboarding`.
  - Onboarding submission creates venue and updates profile.
  - Logout clears session.

