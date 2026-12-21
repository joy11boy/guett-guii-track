import 'alert_model.dart';
import 'database_helper.dart';

class AlertService {
  final List<AnimalAlert> _alerts = [];

  List<AnimalAlert> get alerts => List.unmodifiable(_alerts);

  // Charger les alertes depuis SQLite
  Future<void> loadAlerts() async {
    final data = await DatabaseHelper.instance.getAlerts();

    _alerts.clear();

    _alerts.addAll(
      data.map((item) => AnimalAlert.fromMap(item)),
    );
  }

  // Enregistrer une nouvelle alerte
  Future<void> addAlert({
    required String animalId,
    required String animalName,
    required String type,
    required double latitude,
    required double longitude,
  }) async {
    final alert = AnimalAlert(
      animalId: animalId,
      animalName: animalName,
      type: type,
      date: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
    );

    final id = await DatabaseHelper.instance.insertAlert(
      alert.toMap(),
    );

    _alerts.add(
      AnimalAlert(
        id: id,
        animalId: animalId,
        animalName: animalName,
        type: type,
        date: alert.date,
        latitude: latitude,
        longitude: longitude,
      ),
    );
  }

  // Supprimer une alerte
  Future<void> deleteAlert(int id) async {
    await DatabaseHelper.instance.deleteAlert(id);

    _alerts.removeWhere((alert) => alert.id == id);
  }
}
