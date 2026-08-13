import 'dart:ui' show TextDirection;

import 'package:flutter_test/flutter_test.dart';
import 'package:fomo_club/core/ui.dart';
import 'package:fomo_club/features/auth/app_user.dart';
import 'package:fomo_club/features/culture_lab/culture_lab_models.dart';
import 'package:fomo_club/features/fuel/fuel_models.dart';
import 'package:fomo_club/features/fuel/fuel_seed.dart';
import 'package:fomo_club/features/hospitality/hospitality_models.dart';
import 'package:fomo_club/features/orders/order_models.dart';
import 'package:fomo_club/features/outside_run/outside_run_models.dart';

void main() {
  group('AppRole', () {
    test('new and unknown roles are safely treated as employees', () {
      expect(AppRole.fromWire(null), AppRole.employee);
      expect(AppRole.fromWire('something-new'), AppRole.employee);
    });

    test('legacy office boy values map to Pantry Crew', () {
      expect(AppRole.fromWire('office_boy'), AppRole.pantry);
      expect(AppRole.fromWire('pantry'), AppRole.pantry);
    });
  });

  group('OrderStatus', () {
    test('follows the pantry workflow in order', () {
      expect(OrderStatus.pending.next, OrderStatus.preparing);
      expect(OrderStatus.preparing.next, OrderStatus.onTheWay);
      expect(OrderStatus.onTheWay.next, OrderStatus.served);
      expect(OrderStatus.served.next, isNull);
    });

    test('maps legacy done orders to served', () {
      expect(OrderStatus.fromWire('done'), OrderStatus.served);
    });
  });

  group('Fuel models', () {
    const item = FuelCatalogItem(
      id: 'test_latte',
      name: 'Test Latte',
      description: 'For tests that became meetings.',
      category: FuelCategory.hot,
      imageAsset: 'assets/test.webp',
      sortOrder: 1,
      ingredientIds: ['coffee', 'milk'],
      sizes: ['Regular', 'Large'],
      variants: ['Classic', 'Agency'],
      sugars: ['No sugar', '1 tsp'],
      milks: ['Full cream', 'Oat'],
      temperatures: ['Hot'],
      moods: [FuelMood.focus],
    );

    test('ingredient availability disables dependent catalog items', () {
      expect(item.isAvailable({'coffee': true, 'milk': true}), isTrue);
      expect(item.isAvailable({'coffee': true, 'milk': false}), isFalse);
    });

    test(
      'customized order lines round-trip and retain a stable fingerprint',
      () {
        const line = FuelOrderLine(
          itemId: 'test_latte',
          itemName: 'Test Latte',
          imageAsset: 'assets/test.webp',
          quantity: 2,
          size: 'Large',
          variant: 'Agency',
          sugar: '1 tsp',
          milk: 'Oat',
          temperature: 'Hot',
          note: 'Less foam',
        );

        final restored = FuelOrderLine.fromMap(line.toMap());
        expect(restored.quantity, 2);
        expect(restored.optionsSummary, 'Large · Agency · 1 tsp · Oat · Hot');
        expect(restored.fingerprint, line.fingerprint);
      },
    );

    test('stored quantities are clamped to the per-line production limit', () {
      final restored = FuelOrderLine.fromMap({
        'item_id': 'test_latte',
        'item_name': 'Test Latte',
        'image_asset': 'assets/test.webp',
        'quantity': 999,
      });
      expect(restored.quantity, 10);
    });

    test(
      '7.0 menu ships unique lightweight art and all department signatures',
      () {
        final ids = FuelSeed.catalog.map((item) => item.id).toSet();
        expect(ids, contains('golden_hour'));
        expect(ids, contains('purple_rush'));
        expect(ids, contains('deadline_defender'));
        expect(ids, contains('americano'));
        expect(ids, contains('hot_chocolate'));
        expect(ids, contains('energy_drink'));
        expect(ids, contains('croissant'));
        expect(ids, contains('feedback_cooler'));
        expect(ids, contains('render_shot'));
        expect(ids, contains('heavy_timeline_snack'));
        expect(ids, contains('roi_boost'));
        expect(ids, contains('budget_depleted'));
        expect(ids, contains('aesthetic_matcha'));
        expect(ids, contains('brainstorming_juice'));
        expect(FuelSeed.catalog, hasLength(37));
        expect(
          FuelSeed.catalog.every(
            (item) => item.imageAsset.startsWith(BuiltInFuelVisuals.scheme),
          ),
          isTrue,
        );
        expect(
          FuelSeed.catalog.map((item) => item.imageAsset).toSet(),
          hasLength(FuelSeed.catalog.length),
        );
      },
    );

    test('private inventory contains quantities and reorder thresholds', () {
      expect(FuelSeed.inventory, hasLength(42));
      expect(
        FuelSeed.inventory.every(
          (item) => item.quantity >= 0 && item.reorderLevel >= 0,
        ),
        isTrue,
      );
      expect(
        FuelSeed.inventory.map((item) => item.category).toSet(),
        containsAll(['Coffee', 'Milk', 'Consumables', 'Fridge']),
      );
    });

    test('every menu ingredient is backed by seeded inventory', () {
      final inventoryIds = FuelSeed.inventory.map((item) => item.id).toSet();
      final missing = FuelSeed.catalog
          .expand((item) => item.ingredientIds)
          .where((id) => !inventoryIds.contains(id))
          .toSet();
      expect(missing, isEmpty);
    });

    test('fuel levels stay inside the UI meter range', () {
      for (final catalogItem in FuelSeed.catalog) {
        expect(catalogItem.fuelLevel, inInclusiveRange(0, 100));
        expect(catalogItem.fuelLevelLabel, isNotEmpty);
      }
    });

    test('priority engine keeps VIP and emergency ahead of standard', () {
      expect(
        OrderPriority.vip.sortWeight,
        lessThan(OrderPriority.emergency.sortWeight),
      );
      expect(
        OrderPriority.emergency.sortWeight,
        lessThan(OrderPriority.scheduled.sortWeight),
      );
      expect(
        OrderPriority.scheduled.sortWeight,
        lessThan(OrderPriority.standard.sortWeight),
      );
      expect(
        OrderPriority.boosted.sortWeight,
        OrderPriority.scheduled.sortWeight,
      );
      expect(
        OrderPriority.boosted.queueWeight,
        lessThan(OrderPriority.scheduled.queueWeight),
      );
      expect(OrderPriority.fromWire('coin_boost'), OrderPriority.boosted);
    });
  });

  group('Mixed Arabic and English copy', () {
    test('uses the first strong character as paragraph direction', () {
      expect(naturalTextDirection('البريف Deadline وصل'), TextDirection.rtl);
      expect(naturalTextDirection('Deadline وصل دلوقتي'), TextDirection.ltr);
    });
  });

  group('Hospitality 3.1 models', () {
    test('wire values preserve the guest language and service protocol', () {
      expect(GuestLanguage.fromWire('arabic'), GuestLanguage.arabic);
      expect(
        HospitalityProtocol.fromWire('deep_focus'),
        HospitalityProtocol.deepFocus,
      );
      expect(HospitalityProtocol.pitchWin.wireName, 'pitch_win');
    });

    test('boardroom package builds one production line per required item', () {
      final lines = HospitalityPackages.buildItems(
        protocol: HospitalityProtocol.boardroom,
        catalog: FuelSeed.catalog,
        guestCount: 3,
      );

      expect(lines, hasLength(3));
      expect(lines.map((line) => line.itemId), contains('cappuccino'));
      expect(lines.every((line) => line.quantity == 3), isTrue);
      expect(lines.fold<int>(0, (total, line) => total + line.quantity), 9);
    });

    test('hospitality availability follows the shared ingredient stock', () {
      expect(
        HospitalityPackages.isAvailable(
          protocol: HospitalityProtocol.welcome,
          catalog: FuelSeed.catalog,
          stock: const {'mineral_water': true},
        ),
        isTrue,
      );
      expect(
        HospitalityPackages.isAvailable(
          protocol: HospitalityProtocol.welcome,
          catalog: FuelSeed.catalog,
          stock: const {'mineral_water': false},
        ),
        isFalse,
      );
    });

    test('default room routing contains one explicit boardroom', () {
      expect(HospitalityRooms.defaults, isNotEmpty);
      expect(
        HospitalityRooms.defaults.where((room) => room.isBoardroom),
        hasLength(1),
      );
    });
  });

  group('Outside Run 4.0 settlement', () {
    test('wire values preserve run and payment states', () {
      expect(OutsideRunStatus.fromWire('closed'), OutsideRunStatus.locked);
      expect(OutsideRunStatus.fromWire('completed'), OutsideRunStatus.settled);
      expect(
        OutsideRunPaymentMethod.fromWire('instapay'),
        OutsideRunPaymentMethod.instaPay,
      );
      expect(OutsideRunPaymentMethod.instaPay.wireName, 'instapay');
    });

    test('parses EGP text directly into exact integer piasters', () {
      expect(OutsideRunMoney.parseMinor('250.75'), 25075);
      expect(OutsideRunMoney.parseMinor('250,75'), 25075);
      expect(OutsideRunMoney.parseMinor('1,250.75'), 125075);
      expect(OutsideRunMoney.parseMinor('.5'), 50);
      expect(OutsideRunMoney.parseMinor('1.005'), isNull);
      expect(OutsideRunMoney.parseMinor('-10'), isNull);
      expect(OutsideRunMoney.parseMinor('1e3'), isNull);
    });

    test('splits every invoice component and reconciles exactly', () {
      final shares = OutsideRunSettlement.calculate(
        participants: const [
          OutsideRunSettlementInput(userId: 'member-a', subtotalMinor: 10000),
          OutsideRunSettlementInput(userId: 'member-b', subtotalMinor: 5000),
        ],
        deliveryFeeMinor: 3000,
        taxMinor: 1500,
        discountMinor: 1500,
        otherFeesMinor: 0,
      );

      expect(shares[0].deliveryShareMinor, 2000);
      expect(shares[1].deliveryShareMinor, 1000);
      expect(shares[0].taxShareMinor, 1000);
      expect(shares[1].taxShareMinor, 500);
      expect(shares[0].discountShareMinor, 1000);
      expect(shares[1].discountShareMinor, 500);
      expect(shares[0].totalMinor, 12000);
      expect(shares[1].totalMinor, 6000);
      expect(
        shares.fold<int>(0, (total, share) => total + share.totalMinor),
        18000,
      );
    });

    test(
      'assigns remainder piasters deterministically without losing money',
      () {
        final shares = OutsideRunSettlement.calculate(
          participants: const [
            OutsideRunSettlementInput(userId: 'b', subtotalMinor: 100),
            OutsideRunSettlementInput(userId: 'a', subtotalMinor: 100),
            OutsideRunSettlementInput(userId: 'c', subtotalMinor: 100),
          ],
          deliveryFeeMinor: 1,
          taxMinor: 1,
          discountMinor: 1,
          otherFeesMinor: 1,
        );

        expect(
          shares.fold<int>(
            0,
            (total, share) => total + share.deliveryShareMinor,
          ),
          1,
        );
        expect(
          shares.fold<int>(0, (total, share) => total + share.taxShareMinor),
          1,
        );
        expect(
          shares.fold<int>(
            0,
            (total, share) => total + share.otherFeesShareMinor,
          ),
          1,
        );
        expect(
          shares.fold<int>(
            0,
            (total, share) => total + share.discountShareMinor,
          ),
          1,
        );
        expect(
          shares.fold<int>(0, (total, share) => total + share.totalMinor),
          302,
        );

        final byId = {for (final share in shares) share.userId: share};
        expect(byId['a']!.deliveryShareMinor, 1);
        expect(byId['a']!.taxShareMinor, 1);
        expect(byId['a']!.otherFeesShareMinor, 1);
        expect(byId['a']!.discountShareMinor, 1);
      },
    );

    test('reconciles a matrix of uneven subtotals and shared amounts', () {
      for (var seed = 1; seed <= 80; seed++) {
        final inputs = <OutsideRunSettlementInput>[
          OutsideRunSettlementInput(
            userId: 'member-c',
            subtotalMinor: 97 + seed,
          ),
          OutsideRunSettlementInput(
            userId: 'member-a',
            subtotalMinor: 149 + (seed * 2),
          ),
          OutsideRunSettlementInput(
            userId: 'member-b',
            subtotalMinor: 211 + (seed * 3),
          ),
        ];
        final delivery = seed.remainder(17);
        final tax = (seed * 3).remainder(23);
        final fees = (seed * 5).remainder(29);
        final discount = (seed * 7).remainder(31);
        final shares = OutsideRunSettlement.calculate(
          participants: inputs,
          deliveryFeeMinor: delivery,
          taxMinor: tax,
          discountMinor: discount,
          otherFeesMinor: fees,
        );

        final food = inputs.fold<int>(
          0,
          (total, participant) => total + participant.subtotalMinor,
        );
        expect(
          shares.fold<int>(0, (total, share) => total + share.totalMinor),
          food + delivery + tax + fees - discount,
          reason: 'seed $seed must reconcile to the invoice',
        );
        expect(
          shares.every((share) => share.totalMinor >= 0),
          isTrue,
          reason: 'seed $seed cannot create a negative member total',
        );
      }
    });

    test('rejects duplicate participant IDs', () {
      expect(
        () => OutsideRunSettlement.calculate(
          participants: const [
            OutsideRunSettlementInput(userId: 'same', subtotalMinor: 100),
            OutsideRunSettlementInput(userId: 'same', subtotalMinor: 200),
          ],
          deliveryFeeMinor: 0,
          taxMinor: 0,
          discountMinor: 0,
          otherFeesMinor: 0,
        ),
        throwsArgumentError,
      );
    });

    test('rejects a discount larger than the complete invoice', () {
      expect(
        () => OutsideRunSettlement.calculate(
          participants: const [
            OutsideRunSettlementInput(userId: 'member-a', subtotalMinor: 1000),
          ],
          deliveryFeeMinor: 0,
          taxMinor: 0,
          discountMinor: 1001,
          otherFeesMinor: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Culture Lab 5.1 Arabic domain', () {
    final arabicText = RegExp(r'[\u0600-\u06FF]');

    test(
      'funny presets preserve wire values and Creative SOS stays playful',
      () {
        expect(
          CultureBoostPreset.fromWire('make_the_logo_bigger'),
          CultureBoostPreset.makeLogoBigger,
        );
        expect(CultureBoostPreset.creativeSos.wireName, 'creative_sos');
        expect(CultureBoostPreset.creativeSos.helper, contains('للهزار'));
        expect(
          CultureBoostPreset.values.map((preset) => preset.wireName).toSet(),
          hasLength(CultureBoostPreset.values.length),
        );
        expect(
          CultureProtocol.values.map((protocol) => protocol.wireName).toSet(),
          hasLength(CultureProtocol.values.length),
        );
        for (final preset in CultureBoostPreset.values) {
          expect(arabicText.hasMatch(preset.label), isTrue);
          expect(arabicText.hasMatch(preset.helper), isTrue);
        }
      },
    );

    test('daily poll selection is stable and always has three options', () {
      final date = DateTime(2026, 8, 9);
      final first = DailyPollTemplate.forDate(date);
      final second = DailyPollTemplate.forDate(date);
      expect(first.question, second.question);
      expect(first.options, hasLength(3));
      expect(first.options.toSet(), hasLength(3));
      expect(arabicText.hasMatch(first.question), isTrue);
      expect(first.options.every(arabicText.hasMatch), isTrue);
    });

    test('Culture Clock uses Monday for weekly recap keys', () {
      final sunday = DateTime(2026, 8, 9, 22);
      expect(CultureClock.startOfWeek(sunday), DateTime(2026, 8, 3));
      expect(CultureClock.weekKey(sunday), 'week_20260803');
      expect(CultureClock.dayKey(sunday), 'daily_20260809');
    });

    test('Roulette winner is deterministic and always a participant', () {
      const participants = ['member-c', 'member-a', 'member-b'];
      final winnerA = PantryRoulettePicker.pickWinnerId(
        roundId: 'round-1',
        participantIds: participants,
        salt: 912,
      );
      final winnerB = PantryRoulettePicker.pickWinnerId(
        roundId: 'round-1',
        participantIds: participants.reversed,
        salt: 912,
      );
      expect(winnerA, winnerB);
      expect(participants, contains(winnerA));
    });

    test('Roulette rejects fewer than two unique participants', () {
      expect(
        () => PantryRoulettePicker.pickWinnerId(
          roundId: 'round-1',
          participantIds: const ['same', 'same'],
          salt: 1,
        ),
        throwsArgumentError,
      );
    });

    test('Secret Treat Drop hides sender only while waiting', () {
      final boost = CultureBoost(
        id: 'boost-1',
        senderId: 'sender',
        senderName: 'Mona',
        recipientId: 'recipient',
        recipientName: 'Salma',
        itemId: 'espresso',
        itemName: 'Espresso',
        imageAsset: 'assets/images/fuel/espresso.webp',
        message: 'You survived the feedback.',
        preset: CultureBoostPreset.kindness,
        protocol: CultureProtocol.solo,
        status: CultureBoostStatus.sent,
        isSecret: true,
        bundleId: '',
        createdAt: DateTime(2026, 8, 9, 10),
        expiresAt: DateTime(2030),
      );
      expect(boost.senderLabelFor('recipient'), 'زميل سري');
      expect(boost.senderLabelFor('sender'), 'MONA');
    });

    test(
      'personal check-in excludes cancelled orders and never ranks people',
      () {
        final now = DateTime(2026, 8, 9, 14);
        PantryOrder order({
          required String id,
          required String itemId,
          required int quantity,
          OrderStatus status = OrderStatus.served,
        }) {
          return PantryOrder(
            id: id,
            items: [
              FuelOrderLine(
                itemId: itemId,
                itemName: itemId,
                imageAsset: '',
                quantity: quantity,
              ),
            ],
            userId: 'member-a',
            userName: 'Member A',
            userEmail: 'member@example.com',
            status: status,
            priority: OrderPriority.standard,
            createdAt: DateTime(2026, 8, 9, 10),
          );
        }

        final snapshot = PersonalCultureSnapshot.fromOrders([
          order(id: '1', itemId: 'espresso', quantity: 2),
          order(id: '2', itemId: 'still_water', quantity: 1),
          order(
            id: '3',
            itemId: 'energy_drink',
            quantity: 4,
            status: OrderStatus.cancelled,
          ),
        ], now: now);

        expect(snapshot.fuelMomentsThisWeek, 2);
        expect(snapshot.caffeinatedItemsToday, 2);
        expect(snapshot.waterItemsThisWeek, 1);
        expect(snapshot.wellbeingNote, contains('مفيش ترتيب'));
      },
    );

    test('personal check-in responds to heavy caffeine without a target', () {
      final snapshot = PersonalCultureSnapshot.fromOrders([
        PantryOrder(
          id: 'heavy-day',
          items: const [
            FuelOrderLine(
              itemId: 'espresso',
              itemName: 'Espresso',
              imageAsset: '',
              quantity: 5,
            ),
          ],
          userId: 'member-a',
          userName: 'Member A',
          userEmail: 'member@example.com',
          status: OrderStatus.served,
          priority: OrderPriority.standard,
          createdAt: DateTime(2026, 8, 9, 10),
        ),
      ], now: DateTime(2026, 8, 9, 14));

      expect(snapshot.caffeinatedItemsToday, 5);
      expect(snapshot.wellbeingNote, contains('مياه'));
      expect(snapshot.wellbeingNote, isNot(contains('هدف')));
    });
  });
}
