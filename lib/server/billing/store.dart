import '../client.dart';
import '../dto/store.dart';

/// What the app may sell this account through the phone's store.
Future<StoreShelf> getStoreShelf() async {
  final res = await apiFetch('/api/billing/store');
  return StoreShelf.fromJson(res.jsonObject());
}

/// Have the server read what this account bought in the store. Safe to repeat.
Future<StoreSync> syncStorePurchases() async {
  final res = await apiFetch('/api/billing/store/sync', method: 'POST');
  return StoreSync.fromJson(res.jsonObject());
}
