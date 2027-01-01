import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../access/plan_sentence.dart';
import '../access/plans.dart';
import '../ds/tokens.dart';
import '../server/dto/billing.dart';
import '../server/dto/store.dart';
import '../server/errors.dart';
import '../server/providers.dart';
import '../ui/button.dart';
import '../ui/confirm_sheet.dart';
import '../ui/notice_modal.dart';
import '../ui/press.dart';
import '../ui/surface.dart';
import '../ui/text.dart';
import 'pack_row.dart';
import 'plan_card.dart';
import 'shelf.dart';
import 'till.dart';

/// Plans and credits, bought through the phone's own store.
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  /// The product being bought, [_restoring] or [_cancelling].
  String? _busy;
  static const _restoring = 'restore';
  static const _cancelling = 'cancel';

  /// Sent to the store's page, and not back yet.
  bool _visiting = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // What is in hand may be from an hour ago, and this screen acts on it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) rereadPlan(ref);
    });
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // The store's own page may have changed the plan, or a booked move may
        // have come due. A purchase in flight asks for itself.
        if (!mounted || _busy != null) return;
        final visited = _visiting;
        _visiting = false;
        visited ? settleStoreVisit(ref) : settlePurchases(ref);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _run(String what, Future<PurchaseOutcome> Function() work, {StoreOffer? offer}) async {
    setState(() => _busy = what);
    Future<void> Function() say;
    try {
      final outcome = await work();
      say = () => _say(outcome, offer);
    } catch (e) {
      debugPrint('[purchases] $what failed: $e');
      final why = e is StateError || e is ServerError ? messageFor(e) : 'Nothing was bought. Try again in a moment.';
      say = () => _notice("That didn't go through", why);
    }
    if (!mounted) return;
    setState(() => _busy = null);
    await say();
  }

  Future<void> _cancel(SubscriptionRecord plan) async {
    final name = planName(plan.plan);
    final until = formatBillingDate(plan.currentPeriodEnd);
    final sure = await showConfirmSheet(
      context,
      eyebrow: 'Subscription',
      title: 'Cancel $name?',
      message:
          'Nothing changes today. You keep $name until $until, and move to Free after that. '
          'Everything you made stays yours.',
      confirmLabel: 'Cancel subscription',
      cancelLabel: 'Keep my plan',
      destructive: true,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = _cancelling);
    Object? failure;
    var stopped = false;
    try {
      stopped = await cancelPlan(ref);
    } catch (e) {
      debugPrint('[purchases] cancel failed: $e');
      failure = e;
    }
    if (!mounted) return;
    setState(() => _busy = null);
    await (failure == null && !stopped
        ? _notice('$name had already ended', "There was nothing left to cancel, and you won't be charged again.")
        : failure == null
        ? _notice('$name is cancelled', "You keep it until $until, and you won't be charged again.")
        : _notice(
            "We couldn't confirm that",
            'Check your plan in Google Play, under Payments & subscriptions. You can cancel it there too.',
          ));
  }

  Future<void> _say(PurchaseOutcome outcome, StoreOffer? offer) => switch (outcome) {
    PurchaseOutcome.cancelled => Future.value(),
    PurchaseOutcome.done when offer == null => _notice(
      'All caught up',
      'Everything you bought here is on your account.',
    ),
    PurchaseOutcome.done when !offer!.isPlan => _notice(
      '${offer.credits} credits are yours',
      "They wait until you need them, and don't run out at the end of the week.",
    ),
    PurchaseOutcome.done when offer!.move == PlanMove.downgrade => _notice(
      "You're moving to ${offer.label}",
      'Your plan stays as it is until the month you paid for ends.',
    ),
    PurchaseOutcome.done when offer!.move == PlanMove.keep => _notice(
      "You're staying on ${offer.label}",
      'The move is off, and your plan renews as before.',
    ),
    PurchaseOutcome.done => _notice(
      'Welcome to ${offer!.label}',
      'Everything it opens is open, here and on your computer.',
    ),
    PurchaseOutcome.pending => _notice(
      'Waiting for the payment',
      'Google Play will finish this once the money is through. It lands on your account by itself.',
    ),
    PurchaseOutcome.arriving => _notice(
      'Paid, and on its way',
      "We couldn't reach your account just now. What you bought shows up here in a few minutes.",
    ),
    PurchaseOutcome.refunded => _notice(
      'You already have a plan',
      "It's billed outside this app, so we gave this one back in full. Google Play returns the money.",
    ),
  };

  Future<void> _notice(String title, String body) =>
      showNoticeModal(context, eyebrow: 'Plans and credits', title: title, action: 'OK', children: [NoticeText(body)]);

  @override
  Widget build(BuildContext context) {
    final shelf = ref.watch(storeShelfProvider).value ?? StoreShelf.empty;
    final prices = ref.watch(storePricesProvider);
    final snapshot = ref.watch(subscriptionProvider).value;
    final plans = shelf.offers.where((o) => o.isPlan).toList();
    final packs = shelf.offers.where((o) => !o.isPlan && o.refusal == null).toList();
    // The one that is lit: the first step up from where the account is.
    final lead = plans.where((o) => o.refusal == null && o.move != PlanMove.downgrade).firstOrNull;
    final inStore = snapshot?.subscription?.provider == 'google_play' && snapshot?.subscription?.status != 'canceled';
    final held = snapshot?.subscription;
    final cancellable = inStore && held != null && !held.cancelAtPeriodEnd && held.pendingPlan == null;
    final elsewhere = plans.any((o) => o.refusal == StoreRefusal.billedElsewhere);
    final settling = plans.any((o) => o.refusal == StoreRefusal.manageInStore);

    VoidCallback? buy(StoreOffer offer) =>
        _busy == null ? () => _run(offer.productId, () => buyOffer(ref, offer), offer: offer) : null;

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Press(
                  onPressed: () => Navigator.of(context).pop(),
                  semanticLabel: 'Back',
                  builder: (context, pressed) => Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: pressed ? Ds.veil : const Color(0x00000000),
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                    ),
                    child: Icon(LucideIcons.chevronLeft, size: 18, color: Ds.mid),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  BrandTitle(
                    snapshot == null ? 'Plans and credits' : "You're on ${planName(snapshot.plan)}",
                    size: BrandTitleSize.hero,
                  ),
                  if (planSentence(snapshot) case final line?) ...[
                    const SizedBox(height: 8),
                    Text(
                      line,
                      style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                    ),
                  ],
                  const SizedBox(height: 28),
                  if (elsewhere) ...[
                    const UiText('Your plan is billed outside this app, so it changes where you bought it.'),
                    const SizedBox(height: 28),
                  ] else ...[
                    for (final offer in plans) ...[
                      PlanCard(
                        offer: offer,
                        price: prices.value?[offer.productId],
                        lit: offer == lead,
                        busy: _busy == offer.productId,
                        onBuy: buy(offer),
                        note: offer.plan == held?.pendingPlan && offer.isPlan
                            ? 'Starts on ${formatBillingDate(held!.pendingPlanAt ?? held.currentPeriodEnd)}'
                            : null,
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (settling || held?.pendingPlan != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 14),
                        child: UiText(
                          held?.pendingPlan == null
                              ? 'To change what happens next with your plan, open it in Google Play.'
                              : 'To cancel your plan altogether, open it in Google Play.',
                          color: Ds.mid,
                        ),
                      ),
                    if (inStore)
                      GkButton(
                        label: 'Manage in Google Play',
                        wide: true,
                        variant: ButtonVariant.outline,
                        onPressed: () async {
                          _visiting = true;
                          final opened = await ref.read(tillProvider).openSubscriptions();
                          if (!opened) _visiting = false;
                          if (!opened && mounted) {
                            await _notice(
                              "Google Play didn't open",
                              'Open it yourself and look under Payments & subscriptions.',
                            );
                          }
                        },
                      ),
                    if (cancellable) ...[
                      const SizedBox(height: 10),
                      GkButton(
                        label: 'Cancel subscription',
                        wide: true,
                        variant: ButtonVariant.outline,
                        busy: _busy == _cancelling,
                        disabled: _busy != null,
                        onPressed: () => _cancel(held),
                      ),
                    ],
                    const SizedBox(height: 28),
                  ],
                  if (packs.isNotEmpty) ...[
                    const BrandTitle('A few more credits', size: BrandTitleSize.chrome),
                    const SizedBox(height: 4),
                    UiText('Bought once, kept until you use them.', step: DsText.ui, color: Ds.mid),
                    const SizedBox(height: 14),
                    Surface(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
                      child: Column(
                        children: [
                          for (final (i, offer) in packs.indexed) ...[
                            if (i > 0) const SizedBox(height: 12),
                            PackRow(
                              offer: offer,
                              price: prices.value?[offer.productId],
                              busy: _busy == offer.productId,
                              onBuy: buy(offer),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (prices.hasError && !prices.isLoading) ...[
                    const SizedBox(height: 16),
                    UiText(
                      "Google Play isn't answering, so the prices are missing.",
                      step: DsText.ui,
                      color: Ds.attention300,
                    ),
                    const SizedBox(height: 10),
                    GkButton(
                      label: 'Try again',
                      variant: ButtonVariant.outline,
                      onPressed: () => ref.invalidate(storePricesProvider),
                    ),
                  ],
                  if (shelf.open) ...[
                    const SizedBox(height: 20),
                    Center(
                      child: Press(
                        onPressed: () => _run(_restoring, () => restorePurchases(ref)),
                        enabled: _busy == null,
                        builder: (context, pressed) => Padding(
                          padding: const EdgeInsets.all(13),
                          child: UiText(
                            _busy == _restoring ? 'Looking…' : 'Restore purchases',
                            step: DsText.ui,
                            color: pressed ? Ds.hi : Ds.mid,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
