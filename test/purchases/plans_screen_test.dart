import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/auth/session.dart';
import 'package:ghostkey/purchases/plans_link.dart';
import 'package:ghostkey/purchases/plans_screen.dart';
import 'package:ghostkey/purchases/shelf.dart';
import 'package:ghostkey/purchases/till.dart';
import 'package:ghostkey/server/dto/auth.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/store.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';

class _FakeTill implements Till {
  _FakeTill([this.result = TillResult.paid]);
  final TillResult result;
  final bought = <String>[];
  int handedOver = 0;

  @override
  bool get here => true;
  @override
  Future<Map<String, String>> prices(String sdkKey, String accountId, List<StoreOffer> offers) async => {
    'ghostkey_basic': '€10.99',
    'ghostkey_standard': '€27.99',
    'credits_300': '€9.99',
  };
  @override
  Future<TillResult> buy(String sdkKey, String accountId, StoreOffer offer) async {
    bought.add('$accountId:${offer.productId}:${offer.move.name}');
    return result;
  }

  @override
  Future<void> restore(String sdkKey, String accountId) async => handedOver++;
  @override
  Future<bool> openSubscriptions() async => true;
}

class _SignedIn extends Session {
  @override
  AuthState build() => const AuthState(
    status: AuthStatus.signedIn,
    user: AuthUser(id: 'acc-1', email: 'a@example.test', emailVerified: true),
  );
}

Map<String, Object?> _plan(String plan, {String change = 'start', String? replaces, String? refusal}) => {
  'product_id': 'ghostkey_$plan',
  'kind': 'subscription',
  'plan': plan,
  'pack': null,
  'label': plan == 'basic' ? 'Basic' : 'Standard',
  'credits': plan == 'basic' ? 190 : 480,
  'change': change,
  'replaces': replaces,
  'available': refusal == null,
  'unavailable_reason': refusal,
};

StoreShelf _shelf(List<Map<String, Object?>> plans) => StoreShelf.fromJson({
  'sdk_key': 'goog_test',
  'products': [
    ...plans,
    {
      'product_id': 'credits_300',
      'kind': 'pack',
      'plan': null,
      'pack': 'chat_messages',
      'label': '300 credits',
      'credits': 300,
      'change': null,
      'replaces': null,
      'available': true,
      'unavailable_reason': null,
    },
  ],
});

Future<void> _show(
  WidgetTester tester, {
  required _FakeTill till,
  required StoreShelf shelf,
  Map<String, Object?> snapshot = const {'plan': 'free'},
  List<StoreSync> syncs = const [StoreSync(refused: false, plan: Plan.basic)],
  Future<void> Function()? cancel,
  VoidCallback? onRead,
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  var asked = 0;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionProvider.overrideWith(_SignedIn.new),
        tillProvider.overrideWithValue(till),
        storeShelfProvider.overrideWith((ref) async => shelf),
        subscriptionProvider.overrideWith((ref) async {
          onRead?.call();
          return SubscriptionSnapshot.fromJson(Map.of(snapshot));
        }),
        planCancelProvider.overrideWithValue(cancel ?? () async => fail('nothing was to be cancelled')),
        storeSyncProvider.overrideWithValue(
          () async => syncs[asked++ < syncs.length - 1 ? asked - 1 : syncs.length - 1],
        ),
      ],
      child: const MaterialApp(home: PlansScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

void main() {
  testWidgets('a free account buys a plan at the store\'s price', (tester) async {
    final till = _FakeTill();
    await _show(tester, till: till, shelf: _shelf([_plan('basic'), _plan('standard')]));
    expect(find.text("You're on Free"), findsOneWidget);
    expect(find.text('€10.99 / month'), findsOneWidget);
    expect(_button('€9.99'), findsOneWidget);

    await tester.tap(_button('Get Basic'));
    await tester.pumpAndSettle();
    expect(till.bought, ['acc-1:ghostkey_basic:start']);
    expect(find.text('Welcome to Basic'), findsOneWidget);
  });

  testWidgets('a plan the server hears of late is asked about again', (tester) async {
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic')]),
      syncs: const [
        StoreSync(refused: false, plan: null),
        StoreSync(refused: false, plan: Plan.basic),
      ],
    );
    await tester.tap(_button('Get Basic'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Basic'), findsOneWidget);
  });

  testWidgets('a cancelled payment says nothing', (tester) async {
    await _show(tester, till: _FakeTill(TillResult.cancelled), shelf: _shelf([_plan('basic')]));
    await tester.tap(_button('Get Basic'));
    await tester.pumpAndSettle();
    expect(find.text('PLANS AND CREDITS'), findsNothing);
    expect(_button('Get Basic'), findsOneWidget);
  });

  testWidgets('a refunded second plan says the money comes back', (tester) async {
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic')]),
      syncs: const [StoreSync(refused: true, plan: null)],
    );
    await tester.tap(_button('Get Basic'));
    await tester.pumpAndSettle();
    expect(find.text('You already have a plan'), findsOneWidget);
  });

  testWidgets('a web subscriber is offered credits and no plan', (tester) async {
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic', refusal: 'billed_elsewhere'), _plan('standard', refusal: 'billed_elsewhere')]),
      snapshot: {
        'plan': 'basic',
        'subscription': {'provider': 'stripe', 'plan': 'basic', 'status': 'active', 'current_period_end': '2027-01-20'},
      },
    );
    expect(find.textContaining('billed outside this app'), findsOneWidget);
    expect(_button('Get Standard'), findsNothing);
    expect(_button('Manage in Google Play'), findsNothing);
    expect(_button('€9.99'), findsOneWidget);
  });

  testWidgets('a Play subscriber moves up, and manages it at the store', (tester) async {
    final till = _FakeTill();
    await _show(
      tester,
      till: till,
      shelf: _shelf([
        _plan('basic', change: 'downgrade', refusal: 'current'),
        _plan('standard', change: 'upgrade', replaces: 'ghostkey_basic'),
      ]),
      snapshot: {
        'plan': 'basic',
        'subscription': {
          'provider': 'google_play',
          'plan': 'basic',
          'status': 'active',
          'current_period_end': '2027-01-20',
        },
      },
      syncs: const [StoreSync(refused: false, plan: Plan.standard)],
    );
    expect(find.text("You're on this one"), findsOneWidget);
    expect(_button('Manage in Google Play'), findsOneWidget);
    await tester.tap(_button('Move up to Standard'));
    await tester.pumpAndSettle();
    expect(till.bought, ['acc-1:ghostkey_standard:upgrade']);
    expect(find.text('Welcome to Standard'), findsOneWidget);
  });

  testWidgets('a Play subscriber cancels here, once they say so', (tester) async {
    final held = <String, Object?>{
      'provider': 'google_play',
      'plan': 'basic',
      'status': 'active',
      'current_period_end': '2027-01-20',
    };
    var cancelled = 0;
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic', refusal: 'current')]),
      snapshot: {'plan': 'basic', 'subscription': held},
      cancel: () async {
        cancelled++;
        held['cancel_at_period_end'] = true;
      },
    );
    await tester.tap(_button('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Keep my plan'));
    await tester.pumpAndSettle();
    expect(cancelled, 0);

    await tester.tap(_button('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Cancel subscription').last);
    await tester.pumpAndSettle();
    expect(cancelled, 1);
    expect(find.text('Basic is cancelled'), findsOneWidget);
    await tester.tap(_button('OK'));
    await tester.pumpAndSettle();
    expect(_button('Cancel subscription'), findsNothing);
    expect(find.textContaining('Ends on'), findsOneWidget);
  });

  testWidgets('a booked move down says when it starts, and can be called off', (tester) async {
    final till = _FakeTill();
    await _show(
      tester,
      till: till,
      syncs: const [StoreSync(refused: false, plan: Plan.standard)],
      shelf: _shelf([
        _plan('basic', change: 'downgrade', refusal: 'booked'),
        _plan('standard', change: 'keep', replaces: 'ghostkey_standard'),
      ]),
      snapshot: {
        'plan': 'standard',
        'subscription': {
          'provider': 'google_play',
          'plan': 'standard',
          'status': 'active',
          'current_period_end': '2027-01-20',
          'pending_plan': 'basic',
          'pending_plan_at': '2027-01-20',
        },
      },
    );
    expect(find.textContaining('then move to Basic'), findsOneWidget);
    expect(find.textContaining('Starts on'), findsOneWidget);
    expect(_button('Manage in Google Play'), findsOneWidget);
    expect(_button('Cancel subscription'), findsNothing);
    await tester.tap(_button('Stay on Standard'));
    await tester.pumpAndSettle();
    expect(till.bought, ['acc-1:ghostkey_standard:keep']);
    expect(find.text("You're staying on Standard"), findsOneWidget);
  });

  testWidgets('cancelling a plan that ended meanwhile says it is over', (tester) async {
    final held = <String, Object?>{
      'provider': 'google_play',
      'plan': 'basic',
      'status': 'active',
      'current_period_end': '2027-01-20',
    };
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic', refusal: 'current')]),
      snapshot: {'plan': 'basic', 'subscription': held},
      cancel: () async {
        held['status'] = 'canceled';
        throw ServerError('no_subscription', 400);
      },
    );
    await tester.tap(_button('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Cancel subscription').last);
    await tester.pumpAndSettle();
    expect(find.text('Basic had already ended'), findsOneWidget);
    await tester.tap(_button('OK'));
    await tester.pumpAndSettle();
    expect(_button('Cancel subscription'), findsNothing);
  });

  testWidgets('back from Google Play, a cancellation made there shows', (tester) async {
    final till = _FakeTill();
    final held = <String, Object?>{
      'provider': 'google_play',
      'plan': 'basic',
      'status': 'active',
      'current_period_end': '2027-01-20',
    };
    await _show(
      tester,
      till: till,
      shelf: _shelf([_plan('basic', refusal: 'current')]),
      snapshot: {'plan': 'basic', 'subscription': held},
    );
    void leaveAndReturn() {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    leaveAndReturn();
    await tester.pumpAndSettle();
    expect(till.handedOver, 0, reason: 'only a visit to the store hands purchases over');

    await tester.tap(_button('Manage in Google Play'));
    held['cancel_at_period_end'] = true;
    leaveAndReturn();
    await tester.pumpAndSettle();
    expect(till.handedOver, 1);
    expect(find.textContaining('Ends on'), findsOneWidget);
    expect(_button('Cancel subscription'), findsNothing);
  });

  testWidgets('opening the screen reads the account again', (tester) async {
    var reads = 0;
    await _show(tester, till: _FakeTill(), shelf: _shelf([_plan('basic')]), onRead: () => reads++);
    expect(reads, 2);
  });

  testWidgets('a cancellation that fails never says it worked', (tester) async {
    await _show(
      tester,
      till: _FakeTill(),
      shelf: _shelf([_plan('basic', refusal: 'current')]),
      snapshot: {
        'plan': 'basic',
        'subscription': {
          'provider': 'google_play',
          'plan': 'basic',
          'status': 'active',
          'current_period_end': '2027-01-20',
        },
      },
      cancel: () async => throw StateError('offline'),
    );
    await tester.tap(_button('Cancel subscription'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Cancel subscription').last);
    await tester.pumpAndSettle();
    expect(find.text("We couldn't confirm that"), findsOneWidget);
    expect(find.text('Basic is cancelled'), findsNothing);
  });

  testWidgets('the link in a notice shows only where something is sold', (tester) async {
    for (final (shelf, shown) in [(StoreShelf.empty, findsNothing), (_shelf([]), findsOneWidget)]) {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [storeShelfProvider.overrideWith((ref) async => shelf)],
          child: const MaterialApp(home: Material(child: PlansLink())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('See plans and credits'), shown);
    }
  });
}
