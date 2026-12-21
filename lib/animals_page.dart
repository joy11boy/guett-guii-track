import 'package:flutter/material.dart';

import 'database_helper.dart';

const Color bg = Color(0xFFF4F8F5);
const Color card = Color(0xFFFFFFFF);
const Color gold = Color(0xFF16803C);
const Color muted = Color(0xFF718078);

String _formatAnimalDate(DateTime? date) {
  if (date == null) return 'Non renseignée';

  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class Animal {
  String id;
  String name;
  String species;
  String sex;
  DateTime? birthDate;
  String? photoPath;
  String healthStatus;
  int? legacyAge;
  double? latitude;
  double? longitude;

  Animal({
    required this.id,
    required this.name,
    required this.species,
    required this.sex,
    this.birthDate,
    this.photoPath,
    this.healthStatus = 'Bon',
    this.legacyAge,
    this.latitude,
    this.longitude,
  });

  String get ageLabel {
    if (birthDate == null) {
      return legacyAge != null
          ? '$legacyAge ans (à confirmer)'
          : 'Non renseigné';
    }

    final now = DateTime.now();

    int years = now.year - birthDate!.year;
    int months = now.month - birthDate!.month;

    if (now.day < birthDate!.day) {
      months--;
    }

    if (months < 0) {
      years--;
      months += 12;
    }

    if (years < 0) {
      return 'Date invalide';
    }

    if (years == 0) {
      return '$months mois';
    }

    if (months == 0) {
      return '$years ans';
    }

    return '$years ans et $months mois';
  }

  // Transformer un animal en données pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'animal_id': id,
      'name': name,
      'species': species,
      'sex': sex,
      'age': legacyAge ?? 0,
      'birth_date': birthDate?.toIso8601String(),
      'photo_path': photoPath,
      'health_status': healthStatus,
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
      legacyAge: map['age'] as int?,
      birthDate: map['birth_date'] != null
          ? DateTime.parse(map['birth_date'])
          : null,
      photoPath: map['photo_path'],
      healthStatus: map['health_status'] ?? 'Bon',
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
          birthDate: DateTime(DateTime.now().year - 3, 1, 1),
          legacyAge: 3,
        ),
        Animal(
          id: 'GG-002',
          name: 'Belle',
          species: 'Chèvre',
          sex: 'Femelle',
          birthDate: DateTime(DateTime.now().year - 2, 1, 1),
          legacyAge: 2,
        ),
        Animal(
          id: 'GG-003',
          name: 'Noir',
          species: 'Mouton',
          sex: 'Mâle',
          birthDate: DateTime(DateTime.now().year - 4, 1, 1),
          legacyAge: 4,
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
    final birthDateController = TextEditingController();
    DateTime? selectedBirthDate;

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
                        TextFormField(
                          controller: birthDateController,
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Date de naissance',
                            suffixIcon: Icon(Icons.calendar_month, color: gold),
                            border: OutlineInputBorder(),
                          ),
                          onTap: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: selectedBirthDate ?? DateTime.now(),
                              firstDate: DateTime(1990),
                              lastDate: DateTime.now(),
                              builder: (context, child) {
                                return Theme(
                                  data: ThemeData.light().copyWith(
                                    colorScheme: const ColorScheme.light(
                                      primary: gold,
                                      onPrimary: Colors.white,
                                      surface: Colors.white,
                                      onSurface: Colors.black87,
                                    ),
                                    datePickerTheme: DatePickerThemeData(
                                      backgroundColor: Colors.white,
                                      headerBackgroundColor: gold,
                                      headerForegroundColor: Colors.white,
                                      todayForegroundColor:
                                          WidgetStateProperty.all(gold),
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );

                            if (pickedDate != null) {
                              setDialogState(() {
                                selectedBirthDate = pickedDate;

                                birthDateController.text =
                                    '${pickedDate.day}/${pickedDate.month}/${pickedDate.year}';
                              });
                            }
                          },
                        ),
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
                      birthDate: selectedBirthDate,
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
                      debugPrint('ERREUR ENREGISTREMENT ANIMAL : $e');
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: 0.50,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 450,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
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
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: addAnimal,
                      icon: const Icon(Icons.add),
                      label: Text(isMobile ? 'Ajouter' : 'Ajouter un animal'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: bg,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 17,
                          vertical: isMobile ? 12 : 17,
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: isMobile ? 16 : 30),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final spacing = 10.0;

                    final columns = constraints.maxWidth < 600 ? 1 : 3;

                    final cardWidth =
                        (constraints.maxWidth - (columns - 1) * spacing) /
                            columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: _stat(
                            'Effectif total',
                            '${animals.length}',
                            Icons.pets,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _stat(
                            'Moutons',
                            '${animals.where((a) => a.species == 'Mouton').length}',
                            Icons.agriculture,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _stat(
                            'Chèvres',
                            '${animals.where((a) => a.species == 'Chèvre').length}',
                            Icons.pets,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                SizedBox(height: isMobile ? 16 : 30),

                SizedBox(
                  width: double.infinity,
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
                                  '${animal.id}  •  ${animal.species}  •  ${animal.sex}  •  '
                                  '${animal.ageLabel}',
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
        ],
      ),
    );
  }

  Widget _stat(String title, String value, IconData icon) {
    return Container(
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
              Text(
                title,
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ],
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

  List<Map<String, dynamic>> vaccinations = [];
  bool isLoadingVaccinations = true;

  @override
  void initState() {
    super.initState();
    loadVaccinations();
  }

  Future<void> loadVaccinations() async {
    final data = await DatabaseHelper.instance.getVaccinations(animal.id);

    if (!mounted) return;

    setState(() {
      vaccinations = data;
      isLoadingVaccinations = false;
    });
  }

  Future<void> addVaccination() async {
    final vaccineController = TextEditingController();
    final periodController = TextEditingController();

    DateTime vaccinationDate = DateTime.now();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: card,
              title: const Text(
                'Nouvelle vaccination',
                style: TextStyle(color: gold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: vaccineController,
                    decoration: const InputDecoration(
                      labelText: 'Nom du vaccin',
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: periodController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Périodicité (en mois)',
                    ),
                  ),
                  const SizedBox(height: 15),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Date de vaccination'),
                    subtitle: Text(
                      '${vaccinationDate.day}/${vaccinationDate.month}/${vaccinationDate.year}',
                      style: const TextStyle(color: gold),
                    ),
                    trailing: const Icon(Icons.calendar_month, color: gold),
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: dialogContext,
                        initialDate: vaccinationDate,
                        firstDate: DateTime(1990),
                        lastDate: DateTime.now(),
                      );

                      if (pickedDate != null) {
                        setDialogState(() {
                          vaccinationDate = pickedDate;
                        });
                      }
                    },
                  ),
                ],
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
                    backgroundColor: gold,
                    foregroundColor: bg,
                  ),
                  onPressed: () async {
                    final vaccineName = vaccineController.text.trim();
                    final period = int.tryParse(periodController.text);

                    if (vaccineName.isEmpty || period == null || period <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Veuillez remplir correctement les champs.',
                          ),
                        ),
                      );
                      return;
                    }

                    await DatabaseHelper.instance.addVaccination(
                      animalId: animal.id,
                      vaccineName: vaccineName,
                      vaccinationDate: vaccinationDate,
                      periodMonths: period,
                    );

                    if (!mounted) return;

                    Navigator.pop(dialogContext);
                    await loadVaccinations();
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

  void editAnimal() {
    final nameController = TextEditingController(text: animal.name);

    final birthDateController = TextEditingController(
      text: animal.birthDate != null
          ? '${animal.birthDate!.day}/${animal.birthDate!.month}/${animal.birthDate!.year}'
          : '',
    );

    String species = animal.species;
    String sex = animal.sex;
    String healthStatus = animal.healthStatus;
    DateTime? selectedBirthDate = animal.birthDate;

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
                        controller: birthDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Date de naissance',
                          suffixIcon: Icon(Icons.calendar_month, color: gold),
                        ),
                        onTap: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: selectedBirthDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime.now(),
                            builder: (context, child) {
                              return Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: gold,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black87,
                                  ),
                                  datePickerTheme: DatePickerThemeData(
                                    backgroundColor: Colors.white,
                                    headerBackgroundColor: gold,
                                    headerForegroundColor: Colors.white,
                                    todayForegroundColor:
                                        WidgetStateProperty.all(gold),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );

                          if (pickedDate != null) {
                            setDialogState(() {
                              selectedBirthDate = pickedDate;

                              birthDateController.text =
                                  '${pickedDate.day}/${pickedDate.month}/${pickedDate.year}';
                            });
                          }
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
                      const SizedBox(height: 15),
                      DropdownButtonFormField<String>(
                        value: healthStatus,
                        decoration: const InputDecoration(
                          labelText: 'État de santé',
                        ),
                        dropdownColor: card,
                        items: ['Bon', 'En observation', 'Malade']
                            .map(
                              (status) => DropdownMenuItem(
                                value: status,
                                child: Text(status),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              healthStatus = value;
                            });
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
                      species: species,
                      sex: sex,
                      birthDate: selectedBirthDate,
                      photoPath: animal.photoPath,
                      healthStatus: healthStatus,
                      legacyAge: animal.legacyAge,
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
                        animal.birthDate = updatedAnimal.birthDate;
                        animal.photoPath = updatedAnimal.photoPath;
                        animal.healthStatus = updatedAnimal.healthStatus;
                        animal.species = updatedAnimal.species;
                        animal.sex = updatedAnimal.sex;
                        animal.legacyAge = updatedAnimal.legacyAge;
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
    final isMobile = MediaQuery.of(context).size.width < 600;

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
                _detail(
                  'Date de naissance',
                  _formatAnimalDate(animal.birthDate),
                ),
                _detail('Âge', animal.ageLabel),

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

                _detail('État de santé', animal.healthStatus),
                _detail('Localisation GPS', 'Non renseignée'),
                _detail('Batterie GPS', 'Non renseignée'),

                SizedBox(height: isMobile ? 16 : 30),

                const Text(
                  'SUIVI VACCINAL',
                  style: TextStyle(
                    color: gold,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                ElevatedButton.icon(
                  onPressed: addVaccination,
                  icon: const Icon(Icons.vaccines),
                  label: const Text('Ajouter une vaccination'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: bg,
                  ),
                ),

                const SizedBox(height: 20),

                if (isLoadingVaccinations)
                  const Center(child: CircularProgressIndicator())
                else if (vaccinations.isEmpty)
                  const Text(
                    'Aucune vaccination enregistrée.',
                    style: TextStyle(color: muted),
                  )
                else
                  ...vaccinations.map((vaccination) {
                    final vaccinationDate = DateTime.parse(
                      vaccination['vaccination_date'],
                    );

                    final nextDate = DateTime.parse(
                      vaccination['next_vaccination_date'],
                    );

                    final isLate = nextDate.isBefore(DateTime.now());

                    return Card(
                      color: bg,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.vaccines, color: gold),
                        title: Text(vaccination['vaccine_name']),
                        subtitle: Text(
                          'Dernière vaccination : '
                          '${vaccinationDate.day}/${vaccinationDate.month}/${vaccinationDate.year}\n'
                          'Prochaine : '
                          '${nextDate.day}/${nextDate.month}/${nextDate.year}',
                        ),
                        trailing: Icon(
                          isLate ? Icons.warning : Icons.check_circle,
                          color: isLate ? Colors.red : Colors.green,
                        ),
                      ),
                    );
                  }),

                SizedBox(height: isMobile ? 16 : 30),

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
