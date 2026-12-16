/// What this build should do about updating. Pure, so it is tested without a
/// phone or a store.
enum UpdateCall {
  /// Nothing to do.
  none,

  /// A newer build is out and has been for a while: offer it, the author may
  /// say not now.
  offer,

  /// A newer build is already downloaded: install it now, before any writing
  /// starts.
  install,

  /// The server no longer serves this build: nothing goes on until it updates.
  required,
}

/// Play updates most phones by itself within a day or two; the offer is for
/// the ones it has not reached by then.
const offerAfterDays = 3;

/// [build] is this app's build number, [minimum] the server's lowest for this
/// platform (null: none set, or it could not be read — never a reason to lock
/// anyone out). The rest is what the store says, all null where there is no
/// store to ask.
UpdateCall updateCall({
  required int build,
  int? minimum,
  bool storeHasUpdate = false,
  bool downloaded = false,
  int? staleDays,
}) {
  if (minimum != null && build < minimum) return UpdateCall.required;
  if (downloaded) return UpdateCall.install;
  if (storeHasUpdate && (staleDays ?? 0) >= offerAfterDays) return UpdateCall.offer;
  return UpdateCall.none;
}
