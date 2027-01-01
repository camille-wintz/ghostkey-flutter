import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../server/dto/store.dart';

/// How a purchase ended at the store. What it gave the account is the server's
/// to say.
enum TillResult {
  paid,
  cancelled,

  /// The store is waiting for the money: cash at a shop, a parent's yes.
  pending,
}

/// The phone's own store: its prices, its payment sheet, its page for managing
/// a plan.
abstract interface class Till {
  /// Whether this phone's store is one we sell in.
  bool get here;

  /// What each product costs, as the store prints it. One it doesn't know is
  /// absent.
  Future<Map<String, String>> prices(String sdkKey, String accountId, List<StoreOffer> offers);

  Future<TillResult> buy(String sdkKey, String accountId, StoreOffer offer);

  /// Hand over what this phone's store account already owns.
  Future<void> restore(String sdkKey, String accountId);

  Future<bool> openSubscriptions();
}

final tillProvider = Provider<Till>((ref) => _RevenueCatTill());

/// RevenueCat, and nothing outside this class knows it. It is told the account
/// id and never a name or an address.
class _RevenueCatTill implements Till {
  final _products = <String, StoreProduct>{};

  // iPhone: `Platform.isIOS` joins once the App Store sells the same products.
  @override
  bool get here => Platform.isAndroid;

  Future<void> _as(String sdkKey, String accountId) async {
    if (!await Purchases.isConfigured) {
      await Purchases.configure(
        PurchasesConfiguration(sdkKey)
          ..appUserID = accountId
          ..deviceIdentifierCollectionMode = DeviceIdentifierCollectionMode.manualOnly,
      );
    } else if (await Purchases.appUserID != accountId) {
      await Purchases.logIn(accountId);
    }
  }

  /// Play calls a plan `ghostkey_basic:monthly`; the part before is ours.
  static String _ours(StoreProduct product) => product.identifier.split(':').first;

  Future<void> _load(List<StoreOffer> offers) async {
    final found = await Future.wait([
      for (final plans in [true, false])
        Purchases.getProducts([
          for (final offer in offers)
            if (offer.isPlan == plans) offer.productId,
        ], productCategory: plans ? ProductCategory.subscription : ProductCategory.nonSubscription),
    ]);
    for (final product in found.expand((list) => list)) {
      _products[_ours(product)] = product;
    }
  }

  @override
  Future<Map<String, String>> prices(String sdkKey, String accountId, List<StoreOffer> offers) async {
    await _as(sdkKey, accountId);
    await _load(offers);
    return _products.map((id, product) => MapEntry(id, product.priceString));
  }

  @override
  Future<TillResult> buy(String sdkKey, String accountId, StoreOffer offer) async {
    await _as(sdkKey, accountId);
    if (!_products.containsKey(offer.productId)) await _load([offer]);
    final product = _products[offer.productId];
    if (product == null) throw StateError("The store doesn't have this right now. Try again in a moment.");
    final replaces = offer.replaces;
    try {
      await Purchases.purchase(
        PurchaseParams.storeProduct(
          product,
          productChangeInfo: offer.move == PlanMove.start || replaces == null
              ? null
              : StoreProductChangeInfo(
                  replaces,
                  replacementMode: switch (offer.move) {
                    // Pays the difference now.
                    PlanMove.upgrade => StoreReplacementMode.chargeProratedPrice,
                    // The month is paid for; the same price again at its end.
                    // Play refuses `deferred` from a plan to itself.
                    PlanMove.keep => StoreReplacementMode.withoutProration,
                    // Waits for the month already paid for.
                    _ => StoreReplacementMode.deferred,
                  },
                ),
        ),
      );
      return TillResult.paid;
    } on PlatformException catch (e) {
      switch (PurchasesErrorHelper.getErrorCode(e)) {
        case PurchasesErrorCode.purchaseCancelledError:
          return TillResult.cancelled;
        case PurchasesErrorCode.paymentPendingError:
          return TillResult.pending;
        case PurchasesErrorCode.productAlreadyPurchasedError:
          // Paid before and never handed over: hand it over now.
          await Purchases.syncPurchasesForResult();
          return TillResult.paid;
        default:
          rethrow;
      }
    }
  }

  @override
  Future<void> restore(String sdkKey, String accountId) async {
    await _as(sdkKey, accountId);
    await Purchases.restorePurchases();
  }

  @override
  Future<bool> openSubscriptions() => launchUrl(
    Uri.parse('https://play.google.com/store/account/subscriptions?package=app.ghostkey'),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
}
