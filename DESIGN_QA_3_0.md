# Design QA — FOMO Club 3.0

## Login patch target

- Runtime background assets:
  - `assets/images/fomo_afterhours_club_portrait_v4.webp`
  - `assets/images/fomo_afterhours_club_wide_v4.webp`
- The image layer has no `BackdropFilter`.
- Local glass values:
  - Main login card blur: `15`.
  - Credential capsule blur: `10`.
- Required captures: mobile portrait, wide browser, keyboard open and password
  field focused.

## Hospitality target

Required end-to-end captures:

1. Employee `HOST` dashboard with at least one active VIP guest.
2. Guest-session builder with Boardroom selected and allergy notes entered.
3. Temporary QR pass and fallback code.
4. Deep Focus room brief showing `NO KNOCK` and `LEAVE QUIETLY`.
5. Pantry main Queue with a VIP hospitality order.
6. Pantry `Guests` tab with an active room brief.
7. Separate Celebration lane after `PITCH WON`.

## Interaction checklist

- Package availability updates from the existing ingredient stock.
- Guest count stays between 1 and 10.
- Pre-arrival rejects times less than 10 minutes away.
- QR and copied code represent the same session and access code.
- Host can check in, refill, celebrate and complete an active session.
- Pantry can check in and complete, but cannot edit guest identity fields.
- Celebration orders do not appear in the daily production Queue.
- VIP hospitality remains ahead of Emergency in the main priority engine.
- Allergy and quiet-delivery instructions remain visible throughout status
  changes.

## Current verification state

Source, assets and data-flow wiring were inspected. Rendered pixel comparison,
`flutter analyze`, `flutter test`, Rules Emulator and live Firebase validation are
blocked in this environment because Flutter/Dart/Firebase runtimes are not
installed.

Final result: **implementation complete; runtime acceptance pending**.
