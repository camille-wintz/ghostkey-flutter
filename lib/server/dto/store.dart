import 'billing.dart';
import 'json.dart';

/// Why the store product can't be bought by this account now.
enum StoreRefusal {
  current,
  billedElsewhere,

  /// The account moves to it when the paid month ends.
  booked,
  manageInStore,
  suspended,

  /// Not something to explain: a pack this plan has no use for.
  other;

  static StoreRefusal? fromWire(String? value) => switch (value) {
    null => null,
    'current' => StoreRefusal.current,
    'billed_elsewhere' => StoreRefusal.billedElsewhere,
    'booked' => StoreRefusal.booked,
    'manage_in_store' => StoreRefusal.manageInStore,
    'suspended' => StoreRefusal.suspended,
    _ => StoreRefusal.other,
  };
}

enum PlanMove {
  start,
  upgrade,
  downgrade,

  /// Stay on the plan in force, and call off the move away from it.
  keep,
}

/// One product the store sells for us: a plan, or a pack of credits. No price:
/// that is the store's, in the buyer's own currency.
class StoreOffer {
  const StoreOffer({
    required this.productId,
    required this.plan,
    required this.label,
    required this.credits,
    required this.move,
    required this.replaces,
    required this.refusal,
  });

  final String productId;

  /// Null on a pack.
  final Plan? plan;
  final String label;

  /// Credits a week on a plan, or in the pack.
  final int credits;

  /// How a plan is reached from the one held.
  final PlanMove move;

  /// The store product a move takes over from.
  final String? replaces;
  final StoreRefusal? refusal;

  bool get isPlan => plan != null;

  static StoreOffer fromJson(Json json) => StoreOffer(
    productId: asString(json['product_id']),
    plan: json['plan'] == null ? null : Plan.fromWire(json['plan'] as String?),
    label: asString(json['label']),
    credits: asInt(json['credits']),
    move: switch (json['change']) {
      'upgrade' => PlanMove.upgrade,
      'downgrade' => PlanMove.downgrade,
      'keep' => PlanMove.keep,
      _ => PlanMove.start,
    },
    replaces: json['replaces'] as String?,
    refusal: asBool(json['available']) ? null : StoreRefusal.fromWire(json['unavailable_reason'] as String? ?? 'other'),
  );
}

/// GET /api/billing/store. No key means the app sells nothing here.
class StoreShelf {
  const StoreShelf({required this.sdkKey, required this.offers});
  static const empty = StoreShelf(sdkKey: null, offers: []);

  final String? sdkKey;
  final List<StoreOffer> offers;

  bool get open => sdkKey != null && offers.isNotEmpty;

  static StoreShelf fromJson(Json json) => StoreShelf(
    sdkKey: json['sdk_key'] as String?,
    offers: asJsonList(json['products']).map(StoreOffer.fromJson).toList(),
  );
}

/// POST /api/billing/store/sync.
class StoreSync {
  const StoreSync({required this.refused, required this.plan});

  /// The plan was given back: another one is already being paid for elsewhere.
  final bool refused;

  /// What the account's subscription bills for now, or null with none running.
  final Plan? plan;

  static StoreSync fromJson(Json json) {
    final subscription = SubscriptionSnapshot.fromJson(json).subscription;
    return StoreSync(
      refused: json['refused'] != null,
      plan: subscription == null || subscription.status == 'canceled' ? null : subscription.plan,
    );
  }
}
