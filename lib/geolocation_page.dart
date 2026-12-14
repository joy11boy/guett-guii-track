import 'database_helper.dart';
import 'animals_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class GeolocationPage extends StatefulWidget {
  const GeolocationPage({super.key});

  @override
  State<GeolocationPage> createState() => _GeolocationPageState();
}

class _GeolocationPageState extends State<GeolocationPage> {
  List<Animal> animals = [];
  bool isLoading = true;
  final MapController mapController = MapController();
  final Map<String, LatLng> animalPositions = {
    'GG-001': LatLng(14.7645, -17.3900), // Pikine
    'GG-002': LatLng(14.7760, -17.3950), // Guédiawaye
    'GG-003': LatLng(14.7167, -17.2730), // Rufisque
  };

  LatLng generateAnimalPosition(String animalId) {
    final positions = {
      'GG-001': LatLng(14.7645, -17.3900), // Pikine
      'GG-002': LatLng(14.7760, -17.3950), // Guédiawaye
      'GG-003': LatLng(14.7167, -17.2730), // Rufisque
      'GG-004': LatLng(14.7810, -17.3600), // Thiaroye
      'GG-005': LatLng(14.7500, -17.4000), // Parcelles Assainies
      'GG-006': LatLng(14.7350, -17.4200), // Grand Yoff
    };

    return positions[animalId] ?? const LatLng(14.7167, -17.4677);
  }

  @override
  void initState() {
    super.initState();
    _loadAnimals();
  }

  Future<void> _loadAnimals() async {
    final data = await DatabaseHelper.instance.getAnimals();

    if (!mounted) return;

    setState(() {
      animals = data.map((item) => Animal.fromMap(item)).toList();

      for (int i = 0; i < animals.length; i++) {
        final animal = animals[i];

        animalPositions[animal.id] = generateAnimalPosition(animal.id);
      }

      isLoading = false;
    });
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
                                'Âge : ${animal.age} ans',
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
}
