import 'dart:async';
import 'dart:math';

import 'package:flutter_map/flutter_map.dart';

import 'alert_service.dart';
import 'voice_alert_service.dart';

import 'database_helper.dart';
import 'animals_page.dart';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class GeolocationPage extends StatefulWidget {
  final AlertService alertService;
  final VoiceAlertService voiceService;

  const GeolocationPage({
    super.key,
    required this.alertService,
    required this.voiceService,
  });

  @override
  State<GeolocationPage> createState() => _GeolocationPageState();
}

class _GeolocationPageState extends State<GeolocationPage> {
  List<Animal> animals = [];
  bool isLoading = true;
  // Mode de géolocalisation
  bool simulationMode = true;
  Timer? simulationTimer;
  final MapController mapController = MapController();
  final Map<String, LatLng> animalPositions = {
    'GG-001': LatLng(14.7645, -17.3900), // Pikine
    'GG-002': LatLng(14.7760, -17.3950), // Guédiawaye
    'GG-003': LatLng(14.7167, -17.2730), // Rufisque
  };
  final Map<String, LatLng> initialPositions = {
    'GG-001': LatLng(14.7811, -17.3601),
    'GG-002': LatLng(14.7809, -17.3599),
    'GG-003': LatLng(14.7812, -17.3600),
    'GG-004': LatLng(14.7810, -17.3600),
    'GG-005': LatLng(14.7808, -17.3601),
    'GG-006': LatLng(14.7809, -17.3602),
  };
  // Paramètres de la zone autorisée
  final Map<String, double> animalZoneRadius = {
    'GG-001': 500.0,
    'GG-002': 500.0,
    'GG-003': 500.0,
    'GG-004': 500.0,
    'GG-005': 500.0,
    'GG-006': 500.0,
  };
  final Map<String, bool> animalZoneStatus = {};
  final Map<String, double> animalDirections = {};

  bool isReturningToZone = false;
  int outsideZoneCounter = 0;

  // État du déplacement collectif
  bool isHerdLeaving = true;
  bool isHerdReturning = false;

  // Centre actuel du déplacement collectif
  LatLng? herdTarget;
  int herdCycleCounter = 0;

  LatLng generateAnimalPosition(String animalId) {
    return initialPositions[animalId] ?? const LatLng(14.7810, -17.3600);
  }

  @override
  void initState() {
    super.initState();
    _initializePage();
  }

  Future<void> _initializePage() async {
    // Charger les messages vocaux sauvegardés
    await widget.voiceService.loadVoiceAlerts();

    // Charger les animaux enregistrés
    await _loadAnimals();

    // Démarrer la simulation
    if (mounted && simulationMode) {
      startSimulation();
    }
  }

  Future<void> _loadAnimals() async {
    final data = await DatabaseHelper.instance.getAnimals();

    if (!mounted) return;

    setState(() {
      animals = data.map((item) => Animal.fromMap(item)).toList();

      animalPositions.clear();

      for (final animal in animals) {
        if (simulationMode) {
          animalPositions[animal.id] = generateAnimalPosition(animal.id);

          // Initialiser une direction propre à chaque animal
          animalDirections[animal.id] = Random().nextDouble() * 2 * pi;
        } else {
          if (animal.latitude != null && animal.longitude != null) {
            animalPositions[animal.id] = LatLng(
              animal.latitude!,
              animal.longitude!,
            );
          }
        }
      }

      isLoading = false;
    });
  }

  LatLng calculateHerdCenter() {
    if (animalPositions.isEmpty) {
      return initialPositions['GG-004']!;
    }

    double totalLat = 0;
    double totalLon = 0;

    for (final position in animalPositions.values) {
      totalLat += position.latitude;
      totalLon += position.longitude;
    }

    return LatLng(
      totalLat / animalPositions.length,
      totalLon / animalPositions.length,
    );
  }

  LatLng calculateHerdTarget() {
    final center = calculateHerdCenter();

    // Définir une direction de déplacement
    const double direction = 0.8;

    // Déplacer le centre de 600 mètres environ
    const double distance = 0.0054;

    final targetLat = center.latitude + distance * sin(direction);

    final targetLon = center.longitude + distance * cos(direction);

    return LatLng(targetLat, targetLon);
  }

  LatLng generateNextPosition(String animalId) {
    final currentPosition = animalPositions[animalId]!;

    // Centre actuel du troupeau
    final center = calculateHerdCenter();

    // Direction générale vers la destination
    final target = herdTarget ?? center;

    final deltaLat = target.latitude - center.latitude;
    final deltaLon = target.longitude - center.longitude;

    double direction = atan2(deltaLat, deltaLon);

    // Ajouter une légère variation individuelle
    direction += (Random().nextDouble() - 0.5) * 0.4;

    // Calculer la distance de l'animal au centre du troupeau
    final animalDeltaLat = center.latitude - currentPosition.latitude;

    final animalDeltaLon = center.longitude - currentPosition.longitude;

    final distanceFromCenter = sqrt(
      animalDeltaLat * animalDeltaLat + animalDeltaLon * animalDeltaLon,
    );

    // Ramener l'animal vers le groupe s'il s'en éloigne trop
    if (animalId != 'GG-006' && distanceFromCenter > 0.0005) {
      direction = atan2(animalDeltaLat, animalDeltaLon);
    }

    animalDirections[animalId] = direction;

    const double distance = 0.00003;

    return LatLng(
      currentPosition.latitude + distance * sin(direction),
      currentPosition.longitude + distance * cos(direction),
    );
  }

  LatLng generateNearbyPosition(String animalId) {
    final currentPosition = animalPositions[animalId]!;
    debugPrint('Déplacement demandé pour $animalId');
    final center = initialPositions[animalId]!;
    final radius = animalZoneRadius[animalId]!;

    const double step = 0.00001;
    const double minDistance = 10.0;

    // Essayer plusieurs directions aléatoires
    for (int i = 0; i < 20; i++) {
      final direction = Random().nextDouble() * 2 * pi;

      final candidate = LatLng(
        currentPosition.latitude + step * sin(direction),
        currentPosition.longitude + step * cos(direction),
      );

      // Vérifier la limite de la zone personnelle
      if (calculateDistance(center, candidate) > radius) {
        continue;
      }

      // Vérifier la distance avec les autres animaux
      bool validPosition = true;

      for (final other in animals) {
        if (other.id == animalId) continue;

        final otherPosition = animalPositions[other.id];

        if (otherPosition != null &&
            calculateDistance(candidate, otherPosition) < minDistance) {
          validPosition = false;
          break;
        }
      }

      if (validPosition) {
        debugPrint('Nouvelle position acceptée pour $animalId : $candidate');
        return candidate;
      }
    }

    // Si aucune position convenable n'est trouvée,
    // conserver la position actuelle.
    return currentPosition;
  }

  void startSimulation() {
    simulationTimer?.cancel();

    // Initialiser le statut de chaque animal
    for (final animal in animals) {
      final position = animalPositions[animal.id];

      if (position != null) {
        animalZoneStatus[animal.id] = isAnimalInsideZone(animal.id, position);
      }
    }

    // Définir la destination initiale du troupeau
    herdTarget = calculateHerdTarget();

    simulationTimer = Timer.periodic(const Duration(milliseconds: 100), (
      timer,
    ) async {
      if (!mounted) return;

      // Gérer le cycle de déplacement du troupeau
      if (isHerdLeaving) {
        herdCycleCounter++;

        // Après 30 secondes, déclencher le retour
        if (herdCycleCounter >= 300) {
          isHerdLeaving = false;
          isHerdReturning = true;

          // Revenir vers le centre initial du troupeau
          herdTarget = initialPositions['GG-004'];

          debugPrint('Le troupeau commence son retour !');
        }
      }

      final newPositions = <String, LatLng>{};

      // Calculer les nouvelles positions de tous les animaux
      for (final animal in animals) {
        if (!animalPositions.containsKey(animal.id) ||
            !initialPositions.containsKey(animal.id) ||
            !animalZoneRadius.containsKey(animal.id)) {
          continue;
        }

        if (animal.id == 'GG-006') {
          // Little conserve son comportement actuel.
          newPositions[animal.id] = generateNextPosition(animal.id);
        } else {
          // Les autres animaux se déplacent autour de leur position.
          newPositions[animal.id] = generateNearbyPosition(animal.id);
        }
      }

      // Mettre à jour tous les marqueurs simultanément
      setState(() {
        animalPositions.addAll(newPositions);
      });

      // Vérifier individuellement les zones autorisées
      for (final entry in newPositions.entries) {
        await checkAnimalZone(entry.key, entry.value);
      }

      // Vérifier si le troupeau est revenu près de son centre initial
      if (isHerdReturning) {
        final littlePosition = animalPositions['GG-006']!;
        final initialCenter = initialPositions['GG-006']!;

        final distanceToInitial = calculateDistance(
          littlePosition,
          initialCenter,
        );

        if (distanceToInitial <= 20) {
          isHerdReturning = false;
          isHerdLeaving = true;

          herdCycleCounter = 0;

          // Préparer une nouvelle sortie
          herdTarget = calculateHerdTarget();

          debugPrint('Le troupeau est revenu ! Nouveau cycle.');
        }
      }
    });
  }

  double calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371000;

    final lat1 = point1.latitude * pi / 180;
    final lat2 = point2.latitude * pi / 180;

    final deltaLat = (point2.latitude - point1.latitude) * pi / 180;

    final deltaLon = (point2.longitude - point1.longitude) * pi / 180;

    final a =
        pow(sin(deltaLat / 2), 2) +
        cos(lat1) * cos(lat2) * pow(sin(deltaLon / 2), 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  bool isAnimalInsideZone(String animalId, LatLng position) {
    final center = initialPositions[animalId];
    final radius = animalZoneRadius[animalId];

    // Vérifier que la zone existe
    if (center == null || radius == null) {
      return false;
    }

    // Calculer la distance entre l'animal et le centre
    final distance = calculateDistance(center, position);

    // Vérifier si l'animal respecte la limite
    return distance <= radius;
  }

  Future<void> checkAnimalZone(String animalId, LatLng position) async {
    final isInside = isAnimalInsideZone(animalId, position);
    final previousStatus = animalZoneStatus[animalId];

    animalZoneStatus[animalId] = isInside;

    if (previousStatus != null && previousStatus != isInside) {
      final animal = animals.firstWhere((animal) => animal.id == animalId);

      final alertType = isInside
          ? 'Retour dans la zone autorisée'
          : 'Sortie de la zone autorisée';

      final voiceType = isInside ? 'retour_zone' : 'sortie_zone';

      await widget.alertService.addAlert(
        animalId: animalId,
        animalName: animal.name,
        type: alertType,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (widget.voiceService.hasRecording(voiceType)) {
        try {
          await widget.voiceService.playRecording(voiceType);
        } catch (e) {
          debugPrint('Erreur de lecture vocale : $e');
        }
      }

      debugPrint('ALERTE enregistrée : ${animal.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: const MapOptions(
            initialCenter: LatLng(14.7167, -17.4677),
            initialZoom: 12,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.guettgui.track',
              maxZoom: 19,
              errorTileCallback: (tile, error, stackTrace) {
                debugPrint('Erreur de chargement de tuile : $error');
              },
            ),
            CircleLayer(
              circles: animals
                  .where(
                    (animal) =>
                        initialPositions.containsKey(animal.id) &&
                        animalZoneRadius.containsKey(animal.id),
                  )
                  .map((animal) {
                    return CircleMarker(
                      point: initialPositions[animal.id]!,
                      radius: animalZoneRadius[animal.id]!,
                      useRadiusInMeter: true,
                      color: Colors.green.withValues(alpha: 0.15),
                      borderColor: Colors.green,
                      borderStrokeWidth: 2,
                    );
                  })
                  .toList(),
            ),
            MarkerLayer(
              markers: animals
                  .where((animal) => animalPositions.containsKey(animal.id))
                  .map((animal) {
                    return Marker(
                      point: animalPositions[animal.id]!,
                      width: 140,
                      height: 80,
                      child: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: Text(animal.name),
                              content: Text(
                                'Identifiant : ${animal.id}\n'
                                'Espèce : ${animal.species}\n'
                                'Sexe : ${animal.sex}\n'
                                'Date de naissance : '
                                '${animal.birthDate?.toIso8601String().split('T').first ?? 'Non renseignée'}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('Fermer'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 38,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                animal.name,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  })
                  .toList(),
            ),
          ],
        ),
        if (simulationMode)
          Positioned(
            left: 15,
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orangeAccent, width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.science, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'POSITION SIMULÉE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          left: 15,
          top: 15,
          child: Container(
            width: 230,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D29),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD6A83E), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'MES ANIMAUX LOCALISÉS',
                  style: TextStyle(
                    color: Color(0xFFD6A83E),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                ...animals.map((animal) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(
                      Icons.location_on,
                      color: Color(0xFFD6A83E),
                    ),
                    title: Text(
                      animal.name,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    subtitle: Text(
                      animal.id,
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    onTap: () {
                      final position = animalPositions[animal.id];

                      debugPrint('Animal sélectionné : ${animal.name}');
                      debugPrint('Identifiant : ${animal.id}');
                      debugPrint('Position : $position');

                      if (position != null) {
                        mapController.move(position, 16);
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        ),
        // Commandes de zoom
        Positioned(
          right: 20,
          top: 20,
          child: Column(
            children: [
              FloatingActionButton.small(
                heroTag: 'zoom_in',
                onPressed: () {
                  mapController.move(
                    mapController.camera.center,
                    mapController.camera.zoom + 1,
                  );
                },
                child: const Icon(Icons.add),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                heroTag: 'zoom_out',
                onPressed: () {
                  mapController.move(
                    mapController.camera.center,
                    mapController.camera.zoom - 1,
                  );
                },
                child: const Icon(Icons.remove),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                heroTag: 'center_map',
                onPressed: () {
                  mapController.move(const LatLng(14.7167, -17.4677), 12);
                },
                child: const Icon(Icons.my_location),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    simulationTimer?.cancel();
    super.dispose();
  }
}
