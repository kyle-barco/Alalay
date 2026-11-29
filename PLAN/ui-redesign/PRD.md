# UI redesign v2: PRD

| | |
|---|---|
| **Status** | Approved (plan approved by the user on 2026-11-29) |
| **Tier** | L (theme, font, schema column, shared widgets, 10+ screens) |
| **PRD IDs touched** | CC-01, CC-02 (captions kept), HO-01, HO-02, MA-01, MA-02, SE-01, SE-02, SU-01–SU-08, PA-01–PA-09, SA-01–SA-09, CH-01–CH-12, BA-01–BA-05 (presentation only) |

## Why
The first redesign pass (commit e6f61dd) matched palette and structure but not type, density and components. The reference PNGs in `assets/design-reference/png/Light/` are the source of truth; the app should look like them.

## Decisions (user, 2026-11-29)
- Text tokens use the reference sizes; the default text scale goes from 1.3x to 1.0x. Setup's reading check and Settings still let a senior scale up to 2.2x. Saved scales are kept.
- Poppins is bundled (`assets/fonts`, OFL).
- Scope: restyle existing screens, add the small controller pieces they need, add new screens that real data supports (Paalala list, Kasaysayan, Settings, Memory edit, Pamilya).

## Out of scope / not built (see AI_HANDOFF.md for the list)
Dark theme, family-side screens (FamHome, FamPair, FamAddMed, FamilyMedOffer, PairCode), UrgentSeen/UrgentSent, PhotoFallback, A/B/C practice answers, MedEdit.

## Constraints
- Hard rules beat the PNG: every spoken line keeps a caption (CC-01/CC-02); no false claims (no "Online" status, no "ipapaalam ko kay Ana" without sending); no dose fields; photos are never stored; Home, Lai and reminders are never locked.
- `ASSUMPTION:` full-width buttons stay 64 dp tall (CLAUDE.md) though the refs are about 56.
