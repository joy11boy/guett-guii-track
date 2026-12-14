import 'package:flutter/material.dart';

import 'database_helper.dart';

const Color bg = Color(0xFF10131C);
const Color card = Color(0xFF202636);
const Color gold = Color(0xFFE5B94F);
const Color muted = Color(0xFF9299AA);

class Animal {
  String id;
  String name;
  String species;
  String sex;
  int age;
  double? latitude;
  double? longitude;

  Animal({
    required this.id,
    required this.name,
    required this.species,
    required this.sex,
    required this.age,
    this.latitude,
    this.longitude,
  });

  // Transformer un animal en données pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'animal_id': id,
      'name': name,
      'species': species,
      'sex': sex,
      'age': age,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Reconstruire un animal depuis SQLite
  factory Animal.fromMap(Map<String, dynamic> map) {
    return Animal(
      id: map['animal_id'],
      name: map['name'],
      species: map['species'],
      sex: map['sex'],
      age: map['age'],
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}

class AnimalsPage extends StatefulWidget {
  const AnimalsPage({super.key});

  @override
  State<AnimalsPage> createState() => _AnimalsPageState();
}

class _AnimalsPageState extends State<AnimalsPage> {
  final List<Animal> animals = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnimals();
  }

  Future<void> _loadAnimals() async {
    var data = await DatabaseHelper.instance.getAnimals();

    // Si la base est vide, enregistrer les trois animaux exemples
    if (data.isEmpty) {
      final initialAnimals = [
        Animal(
          id: 'GG-001',
          name: 'Mouton Alpha',
          species: 'Mouton',
          sex: 'Mâle',
          age: 3,
        ),
        Animal(
          id: 'GG-002',
          name: 'Belle',
          species: 'Chèvre',
          sex: 'Femelle',
          age: 2,
        ),
        Animal(
          id: 'GG-003',
          name: 'Noir',
          species: 'Mouton',
          sex: 'Mâle',
          age: 4,
        ),
      ];

      for (final animal in initialAnimals) {
        await DatabaseHelper.instance.insertAnimal(animal.toMap());
      }

      // Relire les données après leur enregistrement
      data = await DatabaseHelper.instance.getAnimals();
    }

    setState(() {
      animals.clear();
      animals.addAll(data.map((item) => Animal.fromMap(item)));
      isLoading = false;
    });
  }

  String search = '';

  Future<void> addAnimal() async {
    final formKey = GlobalKey<FormState>();

    final idController = TextEditingController();
    final nameController = TextEditingController();
    final ageController = TextEditingController();

    String species = 'Mouton';
    String sex = 'Mâle';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: card,
              title: const Text('Nouvel animal', style: TextStyle(color: gold)),
              content: SizedBox(
                width: 420,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _field(idController, 'Identifiant (ex : GG-004)'),
                        _field(nameController, 'Nom de l’animal'),
                        _field(ageController, 'Âge en années', number: true),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          value: species,
                          dropdownColor: card,
                          decoration: const InputDecoration(
                            labelText: 'Espèce',
                          ),
                          items: ['Mouton', 'Chèvre', 'Vache', 'Autre']
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              species = value!;
                            });
                          },
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          value: sex,
                          dropdownColor: card,
                          decoration: const InputDecoration(labelText: 'Sexe'),
                          items: ['Mâle', 'Femelle']
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              sex = value!;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler', style: TextStyle(color: muted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: bg,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final id = idController.text.trim();

                    if (animals.any(
                      (animal) => animal.id.toLowerCase() == id.toLowerCase(),
                    )) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Cet identifiant existe déjà.'),
                        ),
                      );
                      return;
                    }

                    final newAnimal = Animal(
                      id: id,
                      name: nameController.text.trim(),
                      species: species,
                      sex: sex,
                      age: int.parse(ageController.text),
                    );

                    try {
                      // Enregistrer dans SQLite
                      await DatabaseHelper.instance.insertAnimal(
                        newAnimal.toMap(),
                      );

                      // Actualiser la liste affichée
                      setState(() {
                        animals.add(newAnimal);
                      });

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Animal ajouté avec succès !'),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Erreur lors de l’enregistrement : $e'),
                        ),
                      );
                    }
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Ce champ est obligatoire';
          }

          if (number && (int.tryParse(value) == null || int.parse(value) < 0)) {
            return 'Saisis un âge valide';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredAnimals = animals.where((animal) {
      return animal.id.toLowerCase().contains(search.toLowerCase()) ||
          animal.name.toLowerCase().contains(search.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: bg,
      body: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mes animaux',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Gérez et identifiez les animaux de votre troupeau.',
                      style: TextStyle(color: muted),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: addAnimal,
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter un animal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: bg,
                    padding: const EdgeInsets.all(17),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            Row(
              children: [
                _stat('Effectif total', '${animals.length}', Icons.pets),
                const SizedBox(width: 15),
                _stat(
                  'Moutons',
                  '${animals.where((a) => a.species == 'Mouton').length}',
                  Icons.agriculture,
                ),
                const SizedBox(width: 15),
                _stat(
                  'Chèvres',
                  '${animals.where((a) => a.species == 'Chèvre').length}',
                  Icons.pets,
                ),
              ],
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: 400,
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    search = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou identifiant...',
                  prefixIcon: const Icon(Icons.search, color: gold),
                  filled: true,
                  fillColor: card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Liste des animaux',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            Expanded(
              child: filteredAnimals.isEmpty
                  ? const Center(
                      child: Text(
                        'Aucun animal trouvé.',
                        style: TextStyle(color: muted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredAnimals.length,
                      itemBuilder: (context, index) {
                        final animal = filteredAnimals[index];

                        return Card(
                          color: card,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: CircleAvatar(
                              backgroundColor: gold.withOpacity(0.15),
                              child: const Icon(Icons.pets, color: gold),
                            ),
                            title: Text(
                              animal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${animal.id}  •  ${animal.species}  •  ${animal.sex}  •  ${animal.age} ans',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: gold,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AnimalDetailsPage(
                                    animal: animal,
                                    onDelete: () async {
                                      await DatabaseHelper.instance
                                          .deleteAnimal(animal.id);
                                      setState(() {
                                        animals.remove(animal);
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: gold, size: 25),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: gold,
                  ),
                ),
                Text(title, style: const TextStyle(color: muted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AnimalDetailsPage extends StatefulWidget {
  final Animal animal;
  final Future<void> Function() onDelete;

  const AnimalDetailsPage({
    super.key,
    required this.animal,
    required this.onDelete,
  });

  @override
  State<AnimalDetailsPage> createState() => _AnimalDetailsPageState();
}

class _AnimalDetailsPageState extends State<AnimalDetailsPage> {
  Animal get animal => widget.animal;

  void editAnimal() {
    final nameController = TextEditingController(text: animal.name);
    final ageController = TextEditingController(text: animal.age.toString());

    String species = animal.species;
    String sex = animal.sex;

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: card,
              title: const Text(
                'Modifier l’animal',
                style: TextStyle(color: gold),
              ),
              content: SizedBox(
                width: 400,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Nom'),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Le nom est obligatoire'
                            : null,
                      ),
                      TextFormField(
                        controller: ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Âge en années',
                        ),
                        validator: (value) {
                          final age = int.tryParse(value ?? '');
                          if (age == null || age < 0) {
                            return 'Saisis un âge valide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: species,
                        decoration: const InputDecoration(labelText: 'Espèce'),
                        items: ['Mouton', 'Chèvre', 'Vache', 'Autre']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => species = value);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        value: sex,
                        decoration: const InputDecoration(labelText: 'Sexe'),
                        items: ['Mâle', 'Femelle']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => sex = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    // Préparer les nouvelles informations
                    final updatedAnimal = Animal(
                      id: animal.id,
                      name: nameController.text.trim(),
                      age: int.parse(ageController.text),
                      species: species,
                      sex: sex,
                      latitude: animal.latitude,
                      longitude: animal.longitude,
                    );

                    try {
                      // Enregistrer les modifications dans SQLite
                      await DatabaseHelper.instance.updateAnimal(
                        animal.id,
                        updatedAnimal.toMap(),
                      );

                      // Actualiser l'objet affiché
                      setState(() {
                        animal.name = updatedAnimal.name;
                        animal.age = updatedAnimal.age;
                        animal.species = updatedAnimal.species;
                        animal.sex = updatedAnimal.sex;
                      });

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Animal modifié avec succès !'),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text('Erreur de modification : $e')),
                      );
                    }
                  },
                  child: const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: gold,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text('Fiche de l’animal'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Container(
            width: 600,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 45,
                    backgroundColor: gold.withOpacity(0.15),
                    child: const Icon(Icons.pets, size: 45, color: gold),
                  ),
                ),

                const SizedBox(height: 20),

                Center(
                  child: Text(
                    animal.name,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: gold,
                    ),
                  ),
                ),

                Center(
                  child: Text(animal.id, style: const TextStyle(color: muted)),
                ),

                const SizedBox(height: 35),

                const Text(
                  'IDENTIFICATION',
                  style: TextStyle(
                    color: gold,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                _detail('Identifiant', animal.id),
                _detail('Nom', animal.name),
                _detail('Espèce', animal.species),
                _detail('Sexe', animal.sex),
                _detail('Âge', '${animal.age} ans'),

                const SizedBox(height: 25),

                const Text(
                  'ÉTAT ET LOCALISATION',
                  style: TextStyle(
                    color: gold,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                _detail('État de santé', 'Bon'),
                _detail('Localisation GPS', 'Non renseignée'),
                _detail('Batterie GPS', 'Non renseignée'),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: editAnimal,
                    icon: const Icon(Icons.edit),
                    label: const Text('Modifier les informations'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: bg,
                      padding: const EdgeInsets.all(17),
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          backgroundColor: card,
                          title: const Text('Supprimer cet animal ?'),
                          content: Text(
                            'Voulez-vous vraiment supprimer ${animal.name} ? '
                            'Cette action est irréversible.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                              },
                              child: const Text('Annuler'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                try {
                                  await widget.onDelete();
                                  Navigator.pop(dialogContext);
                                  Navigator.pop(context);
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Erreur lors de la suppression : $e',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Supprimer cet animal'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.all(17),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: muted)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
