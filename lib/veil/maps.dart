import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/maps.dart';
import '../server/maps/api.dart';

/// The series' maps, for Veil's Maps tab. Read only on the phone: drawing a
/// map, its scale and its trips are the desk's.
final mapsProvider = FutureProvider.autoDispose.family<List<MapSummary>, String>(
  (ref, projectId) => listMaps(projectId),
);

/// One map, opened.
final mapProvider = FutureProvider.autoDispose.family<MapDetail, ({String projectId, String mapId})>(
  (ref, key) => getMap(key.projectId, key.mapId),
);
