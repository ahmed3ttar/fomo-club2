# FOMO Club

FOMO Agency's internal hospitality, pantry and culture app.

## Final private handoff — 7.0.0+18

This package contains the 7.0 agency-fun release: unique lightweight menu art,
mixed Arabic/English text handling, three local mini-games, Pantry Roulette,
Department Signatures, the Agency Mood Meter, Pantry Jukebox, FOMO Coins,
Priority Bribe, Wrong Group Panic and a permanent office guest QR route.

The private Android release key is included so release builds never fall back
to the debug key. Keep this handoff private and archive `android/key.properties`
plus `android/signing/fomo-club-upload.jks`; the same key is required for every
future Android update.

Build Android with the standard Flutter workflow:

```bash
flutter pub get
flutter build apk --release
flutter build appbundle --release
```

For Firebase deployment and iOS/IPA signing requirements, see
[RELEASE_7_0_FINAL_AR.md](RELEASE_7_0_FINAL_AR.md).

Verification recorded for this handoff: Flutter analyze reported no issues,
all 36 Flutter tests passed, the web release compiled successfully, and all 12
backend tests passed. Android artifacts still require a local Android SDK;
signed iOS artifacts require macOS, Xcode and an Apple Developer identity.

## Milestone 6.1 Final — Layout, Egyptian Copy, Admin Menu & Guest QR

- Locked the product layout to LTR so Arabic copy no longer mirrors cards,
  icons, navigation order or branded compositions. Both bottom bars now sit
  inside SafeArea and use compact responsive destinations.
- Rewrote the main login, employee, menu, pantry, hospitality and tracking copy
  in natural Egyptian Arabic; the former “معمل المزاج” name is now **ركن الروقان**.
- Admin can create and edit stock ingredients and complete catalog items from
  the app, including quantities, reorder alerts, category, image, ingredient
  dependencies, modifiers, moods and visibility. No code or Firebase Console
  edit is needed for day-to-day menu changes.
- Guest passes now encode a real HTTPS Firebase Hosting link. A guest can scan
  the printed QR, authenticate anonymously, order from the live available menu
  and follow a four-stage live tracker without installing the staff app.
- Guest pass redemption and ordering are server-validated Callable Functions;
  product identity, image, options, availability and quantity are rebuilt from
  the trusted catalog. Host identity and the access code are excluded from the
  guest response.
- Added nine backend privacy/domain tests, a dependency audit, a source sanity
  checker and an updated end-to-end release guide.

See [RELEASE_6_1_FINAL_AR.md](RELEASE_6_1_FINAL_AR.md),
[SOURCE_VERIFICATION_6_1_AR.md](SOURCE_VERIFICATION_6_1_AR.md) and
[FINAL_RELEASE_GUIDE_AR.md](FINAL_RELEASE_GUIDE_AR.md).

## Milestone 6.0 Final — Release Polish

- Added role-aware push notifications for orders, Boosts, Hospitality and
  Outside Run, with privacy-safe payloads and destination routing.
- Added Remote Config feature flags, Egyptian Barista copy, accent control and
  rotating Daily Poll content. Startup never waits for remote services.
- Daily Polls, the minimal Culture directory and aggregate weekly recap are now
  prepared automatically by scheduled Cloud Functions. No employee or Admin
  sees publish/sync controls.
- Privacy analytics is disabled at native startup and remains off unless the
  explicit Remote Config flag is enabled. Only allowlisted aggregate action
  names are accepted—never names, email addresses, order contents or notes.
- Removed the visible sound control. Seven short local funny cues run only on
  relevant user actions with subtle variation; audio failure cannot block an
  order, vote or navigation.
- Replaced raw Firebase/Firestore exception copy and red technical SnackBars
  with short, dark, Egyptian-Arabic recovery messages.
- Added branded Android/iOS icons and a black FOMO splash, notification-channel
  setup, release-signing hooks, backend tests and the final release guide.

See [RELEASE_6_0_FINAL_AR.md](RELEASE_6_0_FINAL_AR.md),
[PHASE_AUDIT_6_0_AR.md](PHASE_AUDIT_6_0_AR.md) and
[FINAL_RELEASE_GUIDE_AR.md](FINAL_RELEASE_GUIDE_AR.md).

## Milestone 5.1 update — Arabic Funny Experience & Sounds

- Culture Lab is now Arabic-first and RTL across Play, Boosts, Wishlist, Daily
  Poll, personal check-in and weekly recap, including Arabic entry points from
  Employee Home and Command Center.
- The Cairo family is bundled locally in all six weights used by the UI and applied through the
  shared app theme, so Arabic shaping and weight choices do not rely on a
  network font request.
- Every agreed funny preset is now visible in a dedicated discovery rail and
  opens the Boost composer already selected instead of remaining hidden in a
  dropdown.
- Seven short local cues cover Boost/Secret Drop, Choose For Me, Roulette,
  Sarcastic Barista, Latecomer Tax and Poll/Wishlist votes. In 6.0 they run
  automatically with no visible sound control, and playback failure never
  blocks an action.
- The 6.0 backend now prepares the member directory, rotating Daily Poll and
  aggregate recap automatically; no Admin publication step remains in the UI.

See [RELEASE_5_1_AR.md](RELEASE_5_1_AR.md) and
[PHASE_AUDIT_5_1_AR.md](PHASE_AUDIT_5_1_AR.md).

## Milestone 5.0 update — Culture Lab

- Added one shared Culture Lab for active Employee, Pantry and Admin accounts,
  while keeping guest sessions outside the feature.
- Team members can send catalog-backed coffee or snack Boosts, Secret Treat
  Drops and 2–8 person bundles. Claiming a Boost creates one normal-priority
  `orders` document and advances the Boost in the same Firestore transaction.
- Added participant-only Pantry Roulette, a voted Wishlist, a daily three-option
  poll, Choose For Me, Social/Midnight protocols and the agreed funny presets.
- Added employee-only Sarcastic Barista copy and a skippable Latecomer Tax
  Easter egg; Creative SOS remains playful copy and never raises an Emergency
  order.
- Added personal, non-competitive weekly fuel context plus team recaps containing
  totals only—no public caffeine targets, people ranking or individual recap
  records.
- Extended Firestore Rules with minimal member-directory data, participant and
  ownership checks, field allowlists, transaction-bound redemption and
  admin-only recap publication.

See [RELEASE_5_0_AR.md](RELEASE_5_0_AR.md) for the Arabic handoff and
[PHASE_AUDIT_5_0_AR.md](PHASE_AUDIT_5_0_AR.md) for the cross-version audit and
remaining runtime gates.

## Milestone 4.0 update — Outside Run

- Added one shared Outside Run room for Employee, Pantry and Admin accounts.
- Any active member can open a restaurant run with a closing timer, then every
  participant adds and edits only their own order, subtotal and Cash/InstaPay
  preference before the deadline.
- The run captain or an Admin records delivery, tax, discount and other fees,
  then locks the whole bill in one Firestore transaction.
- Shared amounts are allocated proportionally in integer piasters. A stable
  largest-remainder pass assigns the final piasters, so participant totals
  always reconcile exactly to the locked invoice.
- Added Paid/Not Paid tracking, automatic all-paid settlement, a copyable
  per-person summary, live/history views and responsive reduced-motion UI.
- Added `group_runs/{runId}/participants/{uid}` rules with active-account
  access, self-only order edits, organizer/Admin settlement controls and
  `getAfter()` checks that bind participant and roster writes atomically.

See [RELEASE_4_0_AR.md](RELEASE_4_0_AR.md) for the Arabic handoff and
[PHASE_AUDIT_4_0_AR.md](PHASE_AUDIT_4_0_AR.md) for the previous-phase audit and
the final runtime gates.

## Milestone 3.1 update — Living Experience & Private Stock

- Fixed the Guest Desk permission path by aligning legacy `office_boy` profiles
  with the canonical `pantry` role in Firestore rules. The app now replaces raw
  Firestore errors with a deployment/role diagnostic.
- Rebuilt stock as a quantitative, Pantry/Admin-only room with 39 ingredients
  and supplies, reorder thresholds, Healthy/Low/Out alerts and fast quantity
  controls. Employees receive only a product-level available/unavailable flag.
- Expanded the menu to 30 products across coffee, tea, hot drinks, cold drinks,
  energy, water and quick bites, with sugar, milk, roast, brand and flavour
  variants where relevant.
- Added eight original local environment images to Club Shortcuts and Service
  Protocols, plus animated ambient light, entrance motion, press feedback and
  smooth state-preserving tab transitions.
- Added a short original local game-over sting before every explicit sign-out.

See [RELEASE_3_1_AR.md](RELEASE_3_1_AR.md) for the Arabic handoff, inventory
privacy model and required Firestore deployment.

## Milestone 3.0 update — Hospitality & VIP

- Added a first-class `HOST` destination to the employee experience for guest
  sessions, pre-arrival orders and premium room routing.
- Added temporary eight-character guest passes with a real scannable QR,
  automatic expiry, responsive tablet presentation and copyable fallback code.
- Captures guest name, preferred language, room, guest count and allergy/diet
  notes before anything enters production.
- Added Welcome, Boardroom Premium, Onboarding, Pitch Win and Deep Focus
  packages using the existing live catalog and ingredient availability.
- Added VIP Gold Queue orders, room refills, `NO KNOCK` / `LEAVE QUIETLY`
  service instructions and a separate Celebration lane.
- Added a `Guests` destination to the Pantry/Admin Command Center so service
  staff can see room briefs, check guests in, complete sessions and advance
  celebrations without mixing them into daily production.
- Extended Firestore rules with field allowlists, host ownership, role checks,
  guarded session transitions and hospitality-order validation.

The 3.0 patch also restores the original responsive After-hours FOMO image on
the login screen. The background is no longer blurred; only the login card and
credential capsules use a lighter local glass blur.

See [RELEASE_3_0_AR.md](RELEASE_3_0_AR.md) for the Arabic handoff and deployment
checklist.

## Milestone 2.2 update — Cinematic Agency Access

- Rebuilt the existing Firebase login route as a pure-black cinematic access
  screen while preserving the same controllers, authentication call, reset
  flow and `AuthGate` contract.
- Added slow Magenta/Blue ambient motion with Flutter's built-in animation
  APIs and a reduced-motion fallback; no animation package was added.
- Replaced the previous outlined fields with fully frosted capsule fields.
- Embedded the working `RESET` action and password-visibility control inside
  the password capsule.
- Added a deep `PremiumGlassCard`, staggered logo/card/field/button entrance,
  and the existing `UltraNeonButton` press feedback.

See [RELEASE_2_2_AR.md](RELEASE_2_2_AR.md) for the Arabic handoff and final
login-screen verification checklist.

## Milestone 2.1 update — Ultra-Luxury Fuel Experience

- Rebuilt `EmployeeHomeScreen` around a glass search bar, category pills and a
  horizontal product carousel.
- Every carousel product uses a real `Stack` + `Positioned` overlap and a unique
  `Hero` tag; the image breaks out above its glass card.
- Added a full-screen `ItemDetailScreen` with an immersive hero image, glass
  detail sheet, pill selectors, quantity, pantry note and `INITIATE ORDER` CTA.
- Added reusable `PremiumGlassCard` and `UltraNeonButton` components using the
  exact Black `#000000`, Magenta `#D90077` and Blue `#005CFF` identity.
- Replaced the standard bottom navigation with a custom floating glass dock.
- Added a local catalog and ingredient fallback so all 15 bundled product
  photos appear even before an empty Firestore project is seeded.

See [RELEASE_2_1_AR.md](RELEASE_2_1_AR.md) for the Arabic handoff and visual
closure checklist.

## Milestone 2.0 update — Fuel Station

- Replaced the four hard-coded prototype items with a Firestore catalog covering
  Hot, Cold, Water, Snacks, Biscuits and FOMO Specials.
- Added 15 original, optimized product photographs stored locally as Flutter
  assets; the app does not depend on remote image hosts.
- Added real item customization for size, sugar, milk, temperature, quantity and
  pantry notes.
- Added a mission bag/cart, Standard checkout, Morning Schedule with presence
  confirmation, and a long-press Emergency Override with a 30-minute in-app
  cooldown and required reason.
- Added Mood Ordering (`Need Focus`, `Exhausted`, `Chilling`), Signature Drinks,
  `My Usual`, full History, Reorder, live tracking and cancellation.
- Rebuilt the Pantry Command Center with priority sorting, multi-item production
  briefs, component-level stock and a live catalog.
- The first active Admin automatically initializes the catalog and ingredients
  if Firestore is empty. The Admin can also restore it from the Catalog tab.

See [RELEASE_2_0_AR.md](RELEASE_2_0_AR.md) for the Arabic handoff and Firebase
deployment checklist.

## Milestone 1.4 foundation

- Finalized an After-hours Member Pass sign-in screen with a real responsive
  Flutter glass card and large outlined credentials inspired by the supplied
  field treatment rather than copying its generic background.
- Added original portrait and wide FOMO Club environments; the app chooses the
  correct asset for mobile or web/desktop automatically.
- Centered agency logo, guest-list details, animated light scan and rotating
  agency-culture quips.
- Added a working password-reset action from the sign-in screen.
- Replaced the cave effect with an original 1.45-second FOMO sonic logo:
  acceptance tick, rising digital scan, bass bloom and shimmer.
- The entry-sound control was removed; entry audio remains fixed after sign-in.
  Culture Lab cues are also automatic in 6.0 with no visible sound setting.
- Clear `Pending approval` screen instead of the ambiguous `Access is paused`
  message.
- In-app first-Admin guide with the exact signed-in UID and Firestore field
  types.

## Product status

The authentication foundation, Fuel Station, Hospitality & VIP, Outside Run,
Culture Lab and the 6.1 guest/admin release are implemented in the same app and share
the same Firebase project, users, catalog, inventory, orders and role model.
Runtime store signing and physical-device acceptance remain owner-controlled
release gates. See [ROADMAP_AR.md](ROADMAP_AR.md) for the full feature register.

## Access model

Every person signs in through the same screen. The app reads the authenticated
user's document at `users/{uid}` and opens the correct dashboard:

| Role | Dashboard | Permissions |
| --- | --- | --- |
| `employee` | Fuel Station + Host Desk | Personal fuel, guest sessions, Outside Run and full Culture Lab play |
| `pantry` | Command Center + Guests | Service lanes, room briefs, stock, Outside Run and team Culture Lab tools |
| `admin` | Command Center + Guests + Team | Everything Pantry can do, plus roles and full menu/inventory creation and editing; Culture scheduling stays backend-only |

New profiles always start as an inactive `employee`. An admin approves the
account and assigns its role. A client cannot activate or promote itself: the
included Firestore rules reserve both actions for an existing admin.

## First admin bootstrap

1. Enable Email/Password in Firebase Authentication.
2. Create the first admin account in Firebase Authentication.
3. Sign into FOMO Club once. This creates `users/{uid}` as an inactive
   `employee` and opens the **Pending approval** screen.
4. In Firebase Console, copy that account's UID from **Authentication → Users**.
5. Open **Firestore Database → users → copied UID**.
6. Change `role` to the string `admin` and `active` to the Boolean `true` once.
   Do not add these values to the Authentication user record, and do not save
   `true` as text.
7. Return to the app and tap **CHECK ACCESS AGAIN**. The Firestore listener also
   updates automatically after the document is saved.
8. From then on, use the in-app **Team** tab to assign `Pantry Crew` or
   `Employee` access. The current admin cannot demote or pause their own account
   from the app.

The first console edit is the secure bootstrap step; it avoids shipping a
hard-coded admin email, password or promotion code in the client. If the app
still shows **Pending approval**, confirm that you edited the document whose ID
exactly matches the UID displayed in the app and that you are using Firebase
project `fomo-pantry`.

## Adding an employee or Pantry Crew account

1. Create the person's Email/Password account in Firebase Authentication.
2. Ask them to sign in once; they will see a pending/paused access screen.
3. Open **Command Center → Team**, activate the account, then choose:
   - `Employee` for a normal team member.
   - `Pantry Crew` for the office service account.

The next live profile update sends them to the correct dashboard without a
second app, a separate login URL, or an app reinstall.

## Firebase deployment

```bash
firebase login
firebase use fomo-pantry
flutter build web --release
firebase deploy --only firestore:rules,firestore:indexes,functions,remoteconfig,hosting
```

Then run the Flutter app normally:

```bash
flutter pub get
flutter run
```

`flutter pub get` installs the audio player used by the local entry/exit stings
and Culture Lab cues. None of these sounds requires an internet connection;
Culture cues run only after the relevant user action and never block it.

## Fuel Station data

- `users/{uid}` — profile, role, active state and desk.
- `catalog/{itemId}` — live menu, modifiers, local image path, mood tags and
  ingredient dependencies.
- `ingredients/{ingredientId}` — private Pantry/Admin quantities, units and
  reorder thresholds. Employee screens never read this collection.
- `orders/{orderId}` — cart lines, all customizations, mood, priority, schedule,
  user, status and timestamps. Status flow remains
  `pending → preparing → on_the_way → served`.
- `guest_access/{anonymousUid}` — backend-written, expiring link between one
  scanned guest pass and its anonymous Firebase UID. Clients cannot list or
  write this collection.
- `group_runs/{runId}` — restaurant, captain, close time, shared receipt values,
  roster, payment progress and locked totals. Every amount is stored as integer
  piasters rather than a floating-point currency value.
- `group_runs/{runId}/participants/{uid}` — each member's own order, subtotal,
  payment method, exact shared-cost allocation and Paid/Not Paid state.
- `culture_members/{uid}` — minimal active-member directory containing only UID
  and display name for recipient and Roulette selection.
- `boosts/{boostId}` — sender/recipient, catalog item, preset, protocol, expiry,
  claim state and the atomically linked order ID.
- `wishlist/{ideaId}` — team idea, category, voter IDs and active/archived state.
- `polls/{dayKey}/votes/{uid}` — one three-option daily pulse vote per active
  member. Names are hidden by the app, but this is not cryptographic anonymity:
  the UID document ID enforces one vote per account.
- `roulette_rounds/{roundId}` and `culture_recaps/{weekKey}` — participant-only
  picks and backend-published aggregate totals without individual rankings.
- `inventory` and `pending_orders` remain rules-compatible only for the previous
  prototype's existing documents; Version 2 writes all new data to the model above.

The existing Firebase project and native bundle identifiers are intentionally
unchanged. Update the Android/iOS identifiers only after FOMO's final owned
domain is confirmed, then regenerate the Firebase configuration.

## References

- [Firebase Authentication for Flutter](https://firebase.google.com/docs/auth/flutter/start)
- [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started)
- [Secure role-based access](https://firebase.google.com/docs/firestore/solutions/role-based-access)
- [Firestore transactions and batched writes](https://firebase.google.com/docs/firestore/manage-data/transactions)
- [Atomic rule validation with `getAfter()`](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Firestore query security](https://firebase.google.com/docs/firestore/security/rules-query)
- [audioplayers for Flutter](https://pub.dev/packages/audioplayers)
