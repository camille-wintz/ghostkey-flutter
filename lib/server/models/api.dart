import '../client.dart';
import '../dto/models.dart';

/// Every model picker's rows, in display order, as the server offers them to
/// this account (one the big providers do not serve is offered fewer rows).
/// Whether the account may pick a banded row is the access snapshot's to say.
Future<ModelCatalog> getModelCatalog() async {
  final res = await apiFetch('/api/models');
  return ModelCatalog.fromJson(res.jsonObject());
}
