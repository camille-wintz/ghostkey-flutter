import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/api.dart';
import 'billing/api.dart';
import 'connector/api.dart';
import 'dto/auth.dart';
import 'dto/billing.dart';
import 'dto/connector.dart';
import 'dto/models.dart';
import 'dto/projects.dart';
import 'folders/api.dart';
import 'models/api.dart';
import 'projects/api.dart';
import 'series/api.dart';

// Every server read the shelf, the account and the project home make, as
// providers — the React Query cache entries of the RN app. A mutation is a
// plain call to the api followed by `ref.invalidate(...)` of what it moved.
//
// Nothing here is gated on sign-in by a flag: a read while signed out has no
// caller, and the whole cache is dropped on sign-out (`clearServerCache`).

final projectsProvider = FutureProvider.family<List<ProjectMeta>, String?>((ref, folderId) => listProjects(folderId));

final projectProvider = FutureProvider.family<ProjectFull, String>((ref, id) => getProject(id));

final projectWordCountProvider = FutureProvider.family<int, String>((ref, id) => getProjectWordCount(id));

/// The open project's plan, or null when the writer has never opened the
/// board. The chapter list's dots read it, and so does the manuscript band
/// on Apparition's home.
final projectPlanProvider = FutureProvider.family<ProjectPlan?, String>((ref, id) => getProjectPlan(id));

final foldersProvider = FutureProvider<List<Folder>>((ref) async {
  final folders = await listFolders();
  return folders..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
});

/// Series by id, for the shelf's third line. A stale name costs a caption.
final seriesByIdProvider = FutureProvider<Map<String, Series>>((ref) async {
  final series = await listSeries();
  return {for (final s in series) s.id: s};
});

/// Re-read the shelf. These reads live for the whole process, and Android
/// keeps a backgrounded app alive for days, so a book made on the desk only
/// shows up when something asks again. The old shelf stays drawn meanwhile.
Future<void> refreshShelf(WidgetRef ref) {
  ref.invalidate(foldersProvider);
  ref.invalidate(seriesByIdProvider);
  ref.invalidate(projectsProvider);
  ref.invalidate(preferencesProvider);
  return ref.read(projectsProvider(null).future).then((_) {}, onError: (_) {});
}

/// The name to print under a book, or null for an unnamed (implicit) series
/// and for one that has not loaded — both mean "draw a bare book".
String? seriesLabel(Map<String, Series>? series, String seriesId) {
  final found = series?[seriesId];
  if (found == null || found.implicit) return null;
  return found.name;
}

final subscriptionProvider = FutureProvider<SubscriptionSnapshot>((ref) => getSubscription());

/// The plan-access table. `capabilityFrom` reads an absent snapshot as
/// "granted", so a room never locks because a fetch was slow.
final accessProvider = FutureProvider<AccessSnapshot>((ref) => getAccess());

/// The account's preferences. The project home reads `featured_room` from
/// it; the desk's Apps menu is where it changes.
final preferencesProvider = FutureProvider<Preferences>((ref) => getPreferences());

final quotaProvider = FutureProvider<QuotaSnapshot>((ref) => getQuota());

/// The outside apps (Claude, ChatGPT) connected to the account. Let go with the
/// account screen, its only reader: connecting happens in a browser, so every
/// visit asks again.
final connectionsProvider = FutureProvider.autoDispose<List<Connection>>((ref) => listConnections());

final planCatalogProvider = FutureProvider<PlanCatalog>((ref) => getPlanCatalog());

/// The model pickers (GET /api/models), as the server offers them to this
/// account, so it is dropped on sign-out. No fallback list: until it lands
/// the chat picker offers nothing and a turn sends no model.
final modelCatalogProvider = FutureProvider<ModelCatalog>((ref) => getModelCatalog());

/// Drop every server read. Called on sign-out, so the next account on this
/// phone never sees the last one's shelf for a frame.
void clearServerCache(WidgetRef ref) {
  ref.invalidate(projectsProvider);
  ref.invalidate(projectProvider);
  ref.invalidate(projectWordCountProvider);
  ref.invalidate(projectPlanProvider);
  ref.invalidate(foldersProvider);
  ref.invalidate(seriesByIdProvider);
  ref.invalidate(subscriptionProvider);
  ref.invalidate(accessProvider);
  ref.invalidate(modelCatalogProvider);
  ref.invalidate(quotaProvider);
  ref.invalidate(preferencesProvider);
}
