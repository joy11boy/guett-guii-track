class AnimalAlert {
  final int? id;
  final String animalId;
  final String animalName;
  final String type;
  final DateTime date;
  final double latitude;
  final double longitude;

  AnimalAlert({
    this.id,
    required this.animalId,
    required this.animalName,
    required this.type,
    required this.date,
    required this.latitude,
    required this.longitude,
  });

  // Convertir une alerte en données SQLite
  Map<String, dynamic> toMap() {
    return {
      'animal_id': animalId,
      'animal_name': animalName,
      'type': type,
      'date': date.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Reconstruire une alerte à partir de SQLite
  factory AnimalAlert.fromMap(Map<String, dynamic> map) {
    return AnimalAlert(
      id: map['id'] as int,
      animalId: map['animal_id'],
      animalName: map['animal_name'],
      type: map['type'],
      date: DateTime.parse(map['date']),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}
