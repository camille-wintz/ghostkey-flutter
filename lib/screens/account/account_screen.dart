import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/plans.dart';
import '../../access/web_account.dart';
import '../../auth/session.dart';
import '../../ds/tokens.dart';
import '../../server/auth/api.dart';
import '../../server/dto/billing.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../store/active_project.dart';
import '../../ui/button.dart';
import '../../ui/notice_modal.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import 'delete_account_dialog.dart';
import 'password_dialog.dart';
import 'verify_email_notice.dart';

/// The account: who is signed in, what they are on, what is left of it, and
/// the way out. Everything here is read.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  static const route = '/account';

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _signingOut = false;
  bool _deleting = false;

  Future<void> _signOut() async {
    final email = ref.read(sessionProvider).user?.email ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(email),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Sign out', style: TextStyle(color: Ds.destructive)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _signingOut = true);
    final token = ref.read(sessionProvider).refreshToken;
    if (token != null) await postSignout(token);
    await _forgetSession();
  }

  Future<void> _deleteAccount() async {
    final subscription = ref.read(subscriptionProvider).value?.subscription;
    final confirmed = await confirmDeleteAccount(
      context,
      email: ref.read(sessionProvider).user?.email ?? '',
      hasLiveSubscription:
          subscription != null && subscription.status != 'canceled',
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await deleteAccount();
    } catch (e) {
      debugPrint('[account] delete failed: $e');
      if (!mounted) return;
      setState(() => _deleting = false);
      await showNoticeModal(
        context,
        eyebrow: 'Something went wrong',
        title: 'Your account wasn\'t deleted',
        action: 'OK',
        children: [NoticeText(messageFor(e))],
      );
      return;
    }
    await _forgetSession();
  }

  /// What this phone holds for the session, gone — shared by signing out and
  /// by deleting the account.
  Future<void> _forgetSession() async {
    ref.read(activeProjectProvider.notifier).close();
    clearServerCache(ref);
    await ref.read(sessionProvider.notifier).clearSession();
  }

  Future<void> _manage() => openWebAccount(context);

  Future<void> _password() =>
      showPasswordDialog(context, email: ref.read(sessionProvider).user?.email ?? '');

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final snapshot = ref.watch(subscriptionProvider).value;
    final quota = ref.watch(quotaProvider).value;
    final catalog = ref.watch(planCatalogProvider).value;
    final plan = snapshot?.plan;
    final initial = (user?.email ?? '?').trim().isEmpty
        ? '?'
        : (user?.email ?? '?').trim()[0].toUpperCase();

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Ds.edge)),
              ),
              child: Row(
                children: [
                  Press(
                    onPressed: () => Navigator.of(context).pop(),
                    semanticLabel: 'Back to home',
                    builder: (context, pressed) => Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed ? Ds.veil : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(DsGeom.radius),
                      ),
                      child: Icon(
                        LucideIcons.chevronLeft,
                        size: 18,
                        color: Ds.mid,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const BrandTitle('Account', size: BrandTitleSize.chrome),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Ds.accentMix(12),
                          border: Border.all(color: Ds.accentMix(55)),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          initial,
                          style: DsStyle.prose(
                            const DsStep(17, 22),
                            color: Ds.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Eyebrow('Account', color: Ds.accent),
                            const SizedBox(height: 2),
                            UiText(
                              user?.email ?? '—',
                              color: Ds.hi,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Across the header from Sign out at the bottom, so a
                      // thumb reaching for one never lands on the other. Just
                      // the can: a phone has no hover to spell it out on, and
                      // the confirm it opens names what it deletes.
                      Press(
                        onPressed: _deleteAccount,
                        enabled: !_deleting && !_signingOut,
                        semanticLabel: 'Delete account',
                        builder: (context, pressed) => Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Ds.destructive.withValues(
                              alpha: pressed ? 0.2 : 0.12,
                            ),
                            border: Border.all(
                              color: Ds.destructive.withValues(
                                alpha: pressed ? 1 : 0.55,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(DsGeom.radius),
                          ),
                          child: _deleting
                              ? SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Ds.destructive,
                                  ),
                                )
                              : Icon(
                                  LucideIcons.trash2,
                                  size: 16,
                                  color: Ds.destructive,
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (user != null && !user.emailVerified) ...[
                    VerifyEmailNotice(email: user.email),
                    const SizedBox(height: 20),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Ds.surf,
                      border: Border.all(color: Ds.edge),
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Eyebrow('Current plan'),
                                  const SizedBox(height: 4),
                                  _PlanSentence(snapshot: snapshot),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            UiText(
                              plan != null ? planName(plan) : '—',
                              color: Ds.hi,
                              weight: FontWeight.w600,
                            ),
                          ],
                        ),
                        for (final feature
                            in (quota?.features ?? const <FeatureQuota>[])
                                // A feature paid out of the credits has no
                                // counts of its own: the Credits line meters it.
                                .where(
                                  (f) =>
                                      !f.unlimited &&
                                      f.allowance != null &&
                                      f.pool == null,
                                )) ...[
                          const SizedBox(height: 14),
                          _QuotaMeter(
                            feature: feature,
                            asShare: plan != null && plan != Plan.free,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  GkButton(
                    label: 'Manage plan',
                    wide: true,
                    variant: ButtonVariant.outline,
                    onPressed: _manage,
                  ),
                  const SizedBox(height: 20),
                  const Eyebrow('Plans'),
                  const SizedBox(height: 8),
                  for (final rung
                      in (catalog?.plans ?? const <PlanPrice>[]).where(
                        (r) => r.plan != Plan.free,
                      ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _Rung(rung: rung, current: rung.plan == plan),
                    ),
                  const SizedBox(height: 12),
                  Press(
                    onPressed: _password,
                    enabled: !_deleting && !_signingOut,
                    builder: (context, pressed) => Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed ? Ds.veilHi : Ds.veil,
                        borderRadius: BorderRadius.circular(DsGeom.radius),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.keyRound, size: 14, color: Ds.mid),
                          const SizedBox(width: 8),
                          UiText('Password', step: DsText.ui, color: Ds.mid),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: Ds.edge)),
                    ),
                    child: Press(
                      onPressed: _signOut,
                      enabled: !_signingOut,
                      builder: (context, pressed) {
                        final tone = _signingOut ? Ds.destructive : Ds.low;
                        return Container(
                          height: 44,
                          margin: const EdgeInsets.only(top: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: pressed ? Ds.veil : const Color(0x00000000),
                            borderRadius: BorderRadius.circular(DsGeom.radius),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.logOut, size: 14, color: tone),
                              const SizedBox(width: 8),
                              UiText('Sign out', step: DsText.ui, color: tone),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rung extends StatelessWidget {
  const _Rung({required this.rung, required this.current});
  final PlanPrice rung;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final price = formatPrice(rung.amount, rung.currency);
    return Opacity(
      // The rung already in force is dimmed rather than removed: where you
      // are on the ladder is part of what it says.
      opacity: current ? 0.45 : 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Ds.surf,
          border: Border.all(color: Ds.edge),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            Expanded(child: Eyebrow(planName(rung.plan), color: Ds.soft)),
            if (price != null) ...[
              UiText(price, color: Ds.hi, weight: FontWeight.w600),
              if (rung.interval != null) ...[
                const SizedBox(width: 4),
                UiText('/ ${rung.interval}', step: DsText.ui, color: Ds.mid),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// One counted feature and what is left of it.
class _QuotaMeter extends StatelessWidget {
  const _QuotaMeter({required this.feature, required this.asShare});
  final FeatureQuota feature;

  /// A paid plan reads as a share ("60% left"), Free as a count ("18 of 30
  /// credits left") — the desk's `formatLeft`.
  final bool asShare;

  @override
  Widget build(BuildContext context) {
    final allowance = feature.allowance ?? 0;
    // Free's credits since 2026-10-31: none a week, only the signup's and
    // what was bought — a count with no window to fill a bar against.
    final startedOnly = allowance == 0 && feature.unit == QuotaUnit.credits;
    // What is LEFT, and a bar that drains — "0 / 30 credits" read as spent
    // or left depending on who looked.
    final fraction = allowance > 0
        ? ((allowance - feature.used) / allowance).clamp(0.0, 1.0)
        : 0.0;
    final lastTopUp = feature.extrasLastTopup ?? 0;
    final boughtFraction = lastTopUp > 0
        ? (feature.extras / lastTopUp).clamp(0.0, 1.0)
        : 1.0;
    final usage = startedOnly
        ? '${formatQuantity(feature.remaining ?? 0, feature.unit)} left'
        : formatLeft(feature.used, allowance, feature.unit, asShare);
    final resets = switch (feature.cadence) {
      QuotaCadence.lifetime => "Doesn't reset",
      QuotaCadence.weekly => 'Resets weekly — next on ${formatBillingDate(feature.periodEnd)}',
      _ => 'Resets on ${formatBillingDate(feature.periodEnd)}',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: UiText(
                feature.label,
                step: DsText.ui,
                color: Ds.soft,
                maxLines: 1,
              ),
            ),
            Text(
              usage,
              style: DsStyle.ui(
                DsText.ui,
                color: fraction > 0 || startedOnly ? Ds.mid : Ds.attention,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        if (!startedOnly) ...[
          const SizedBox(height: 7),
          _MeterTrack(left: fraction),
        ],
        const SizedBox(height: 7),
        Text(
          resets,
          style: DsStyle.ui(DsText.eyebrow, color: Ds.low, tracking: 0.6),
        ),
        // Bought runs get a bar of their own and never share the window's:
        // they belong to the account, not to this week. Full against the
        // newest pack; two overlapping packs clamp at full.
        if (feature.extras > 0 && !startedOnly) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: UiText(
                  'Bought',
                  step: DsText.ui,
                  color: Ds.soft,
                  maxLines: 1,
                ),
              ),
              Text(
                '${formatQuantity(feature.extras, feature.unit)} left',
                style: DsStyle.ui(
                  DsText.ui,
                  color: Ds.mid,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _MeterTrack(left: boughtFraction),
        ],
      ],
    );
  }
}

/// A meter's 3px bar, filled with what is left (0–1). Empty, it is gold from
/// end to end: "this one is gone" drawn, rather than a fill gone missing.
class _MeterTrack extends StatelessWidget {
  const _MeterTrack({required this.left});
  final double left;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(DsGeom.radiusRound),
      child: LinearProgressIndicator(
        value: left,
        minHeight: 3,
        backgroundColor: left <= 0 ? Ds.attention.withValues(alpha: 0.35) : Ds.edge,
        color: Ds.accent,
      ),
    );
  }
}

/// The line under "Current plan" — what put the account where it is, when
/// there is something to say.
class _PlanSentence extends StatelessWidget {
  const _PlanSentence({required this.snapshot});
  final SubscriptionSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    if (s == null) return const SizedBox.shrink();
    final grant = s.grant;
    final subscription = s.subscription;
    String? line;

    if (grant != null && grant.isGift) {
      // A gift's expiry is the giver's next renewal, not an end date worth
      // naming — the sentence is the rule instead.
      line = subscription != null
          ? '${planName(grant.plan)}, a gift from a friend — it runs as long as they keep their plan. Your ${planName(subscription.plan)} subscription continues.'
          : '${planName(grant.plan)}, a gift from a friend — it runs as long as they keep their plan.';
    } else if (grant != null && grant.isComp) {
      line = grant.expiresAt == null
          ? subscription != null
                ? '${planName(grant.plan)} on the house — yours with no end date. Your ${planName(subscription.plan)} subscription continues.'
                : '${planName(grant.plan)} on the house — yours with no end date.'
          : '${planName(grant.plan)} on the house, until ${formatBillingDate(grant.expiresAt!)}.';
    } else if (subscription != null && subscription.cancelAtPeriodEnd) {
      line = 'Ends on ${formatBillingDate(subscription.currentPeriodEnd)}.';
    } else if (subscription != null) {
      line = 'Renews on ${formatBillingDate(subscription.currentPeriodEnd)}.';
    }

    if (line == null) return const SizedBox.shrink();
    return UiText(line, step: DsText.ui, color: Ds.soft);
  }
}
