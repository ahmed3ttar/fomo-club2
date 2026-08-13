# Design QA — FOMO Club 2.2 Login

## Comparison target

- Source visual truth 1: `/workspace/scratch/5bbc8a687d2a/upload/a7098b3d961bdf89049163e6a8719a60.jpg`.
- Source 1 pixels: `736 × 1308`; used for capsule fields and the embedded reset pill.
- Source visual truth 2: `/workspace/scratch/5bbc8a687d2a/upload/dc3397c7dcab0a1e7e60f76e2ecdf28d(2).jpg`.
- Source 2 pixels: `736 × 1472`; used for card depth, vertical hierarchy and glass treatment.
- Implementation: `LoginScreen` in `lib/features/auth/login_screen.dart`.
- Intended implementation viewport: `393 × 852` logical pixels at device scale factor `1`.
- Implementation screenshot: unavailable in this environment.
- State: signed out, keyboard closed, entrance animation completed.

## Full-view comparison evidence

Blocked. Both supplied reference images were opened and inspected, but the
Flutter implementation cannot be rendered or captured in this environment.
There is no Flutter or Dart SDK available, and a code inspection is not a
substitute for browser/device pixels.

## Focused-region comparison evidence

Blocked for the same reason. The required focused comparisons are:

1. Email/password capsule height, border radius and blur.
2. Embedded `RESET` pill plus visibility icon at narrow widths.
3. Main glass-card opacity, edge contrast and Magenta/Blue light balance.
4. Completed stagger state and reduced-motion state.
5. Keyboard-open scrolling with the login button still reachable.

## Findings

- [P1] Rendered login evidence is unavailable.
  - Location: complete Login screen and focus/keyboard states.
  - Evidence: the two source visuals are available; an implementation capture is not.
  - Impact: exact text wrapping, capsule density, blur intensity, keyboard behavior
    and narrow-screen suffix spacing cannot be accepted from source code alone.
  - Fix: run Flutter, capture the signed-out screen at `393 × 852`, then capture
    Email focus, Password focus, Reset loading and keyboard-open states.

## Required fidelity surfaces

- Fonts and typography: explicit Flutter sizes, weights, line heights and
  letter spacing are implemented; rendered antialiasing and wrapping are unverified.
- Spacing and layout rhythm: compact and regular breakpoints plus scroll behavior
  are implemented; visible safe-area and keyboard rhythm are unverified.
- Colors and visual tokens: code uses Black `#000000`, Magenta `#D90077`, Blue
  `#005CFF` and translucent white only; final compositing is unverified.
- Image quality and asset fidelity: the existing FOMO brand image remains the
  only raster UI asset. Reference photos are design guidance, not runtime assets.
- Copy and content: Agency greeting, private-access status, embedded `RESET` and
  the existing Firebase error/reset copy are present.

## Primary interactions to test

- Invalid form validation keeps Firebase from running.
- Successful login uses the existing Firebase call and plays the entry sound.
- Wrong credentials show the existing error message.
- `RESET` rejects an invalid email, sends for a valid email and shows loading.
- Visibility toggles without changing the password value.
- Button press scales down and disabled/loading states remain readable.
- Reduce Motion stops ambient movement and reveals all content.

Browser console errors checked: no — Flutter runtime unavailable.

## Comparison history

- Iteration 1: source references inspected and production Flutter implementation
  completed; visual comparison blocked before the first rendered capture.

## Implementation checklist

- Run `flutter analyze` and `flutter test`.
- Capture the five states listed above at `393 × 852`.
- Compare each capture with the relevant source treatment in one visual input.
- Fix any P0/P1/P2 findings and repeat until passed.

final result: blocked
