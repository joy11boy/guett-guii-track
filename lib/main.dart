import 'geolocation_page.dart';

import 'package:flutter/material.dart';

import 'animals_page.dart';

void main() {
  runApp(const GuettGuiiApp());
}

const Color background = Color(0xFF10131C);
const Color sidebarColor = Color(0xFF171B27);
const Color cardColor = Color(0xFF202636);
const Color gold = Color(0xFFE5B94F);
const Color lightGold = Color(0xFFFFD978);
const Color mutedText = Color(0xFF9299AA);

class GuettGuiiApp extends StatelessWidget {
  const GuettGuiiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Guett Guii Track',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        fontFamily: 'Arial',
        colorScheme: const ColorScheme.dark(primary: gold, surface: cardColor),
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;

  final List<Map<String, dynamic>> menuItems = [
    {'icon': Icons.dashboard_rounded, 'title': 'Tableau de bord'},
    {'icon': Icons.pets_rounded, 'title': 'Mes animaux'},
    {'icon': Icons.map_rounded, 'title': 'Géolocalisation'},
    {'icon': Icons.notifications_active_rounded, 'title': 'Alertes'},
    {'icon': Icons.settings_rounded, 'title': 'Paramètres'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // BARRE LATERALE
          Container(
            width: 235,
            color: sidebarColor,
            child: Column(
              children: [
                const SizedBox(height: 30),

                // LOGO
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [lightGold, gold],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.pets,
                          color: Color(0xFF171B27),
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GUETT GUII',
                            style: TextStyle(
                              color: lightGold,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            'TRACK',
                            style: TextStyle(
                              color: mutedText,
                              fontSize: 11,
                              letterSpacing: 3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 55),

                const Padding(
                  padding: EdgeInsets.only(left: 22, bottom: 15),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'MENU PRINCIPAL',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),

                // NAVIGATION
                ...List.generate(menuItems.length, (index) {
                  final item = menuItems[index];
                  final selected = selectedIndex == index;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedIndex = index;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 5,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? gold.withOpacity(0.13)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: selected
                            ? Border.all(color: gold.withOpacity(0.35))
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item['icon'],
                            color: selected ? lightGold : mutedText,
                            size: 20,
                          ),
                          const SizedBox(width: 13),
                          Text(
                            item['title'],
                            style: TextStyle(
                              color: selected ? lightGold : mutedText,
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const Spacer(),

                // PROFIL
                Container(
                  margin: const EdgeInsets.all(15),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: gold,
                        child: Icon(Icons.person, color: background),
                      ),
                      SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Éleveur',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'Administrateur',
                            style: TextStyle(color: mutedText, fontSize: 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // CONTENU PRINCIPAL
          Expanded(
            child: selectedIndex == 1
                ? const AnimalsPage()
                : selectedIndex == 2
                ? const GeolocationPage()
                : selectedIndex == 3
                ? const Center(
                    child: Text(
                      'Alertes',
                      style: TextStyle(fontSize: 24, color: lightGold),
                    ),
                  )
                : selectedIndex == 4
                ? const Center(
                    child: Text(
                      'Paramètres',
                      style: TextStyle(fontSize: 24, color: lightGold),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // EN-TETE
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tableau de bord',
                                  style: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 7),
                                Text(
                                  'Bienvenue sur votre espace de gestion.',
                                  style: TextStyle(
                                    color: mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {},
                                  icon: const Icon(
                                    Icons.notifications_none,
                                    color: gold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const CircleAvatar(
                                  backgroundColor: cardColor,
                                  child: Icon(Icons.person, color: lightGold),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 35),

                        // STATISTIQUES
                        const Row(
                          children: [
                            Expanded(
                              child: StatCard(
                                title: 'Animaux',
                                value: '128',
                                subtitle: 'Effectif total',
                                icon: Icons.pets,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: StatCard(
                                title: 'Localisés',
                                value: '120',
                                subtitle: 'Position disponible',
                                icon: Icons.location_on,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: StatCard(
                                title: 'Alertes',
                                value: '03',
                                subtitle: 'À examiner',
                                icon: Icons.warning_amber_rounded,
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: StatCard(
                                title: 'Hors zone',
                                value: '02',
                                subtitle: 'Sorties détectées',
                                icon: Icons.gps_off,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // GRAPHIQUE ET ACTIVITE
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Container(
                                height: 290,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.05),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Activité du troupeau',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    const Text(
                                      'Évolution des animaux localisés',
                                      style: TextStyle(
                                        color: mutedText,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Expanded(
                                      child: CustomPaint(
                                        painter: ActivityChartPainter(),
                                        child: const SizedBox.expand(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: 18),

                            Expanded(
                              flex: 2,
                              child: Container(
                                height: 290,
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'État du troupeau',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 25),
                                    const Center(
                                      child: SizedBox(
                                        width: 130,
                                        height: 130,
                                        child: CircularProgressIndicator(
                                          value: 0.94,
                                          strokeWidth: 13,
                                          backgroundColor: Color(0xFF353B49),
                                          valueColor: AlwaysStoppedAnimation(
                                            gold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    const Center(
                                      child: Text(
                                        '94 %',
                                        style: TextStyle(
                                          fontSize: 24,
                                          color: lightGold,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const Center(
                                      child: Text(
                                        'Animaux localisés',
                                        style: TextStyle(
                                          color: mutedText,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ALERTES
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Alertes récentes',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Voir tout →',
                                    style: TextStyle(
                                      color: lightGold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              const AlertItem(
                                icon: Icons.warning_amber_rounded,
                                title: 'Déplacement inhabituel',
                                description:
                                    'Un animal a quitté sa zone habituelle.',
                                time: 'Il y a 10 minutes',
                              ),
                              const Divider(color: Color(0xFF343A49)),
                              const AlertItem(
                                icon: Icons.battery_alert,
                                title: 'Batterie faible',
                                description:
                                    'La puce de l’animal GG-024 est faible.',
                                time: 'Il y a 30 minutes',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// CARTE STATISTIQUE

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 145,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: lightGold, size: 23),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: lightGold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: mutedText, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

// ALERTES

class AlertItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String time;

  const AlertItem({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: gold.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: lightGold),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(color: mutedText, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(color: gold, fontSize: 10)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: mutedText),
        ],
      ),
    );
  }
}

// GRAPHIQUE

class ActivityChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    final points = [
      Offset(0, size.height * 0.75),
      Offset(size.width * 0.18, size.height * 0.52),
      Offset(size.width * 0.35, size.height * 0.62),
      Offset(size.width * 0.52, size.height * 0.32),
      Offset(size.width * 0.68, size.height * 0.48),
      Offset(size.width * 0.84, size.height * 0.20),
      Offset(size.width, size.height * 0.30),
    ];

    final path = Path()..moveTo(points[0].dx, points[0].dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final paint = Paint()
      ..color = gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);

    final pointPaint = Paint()..color = lightGold;

    for (final point in points) {
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
