import 'geolocation_page.dart';
import 'alerts_page.dart';
import 'alert_service.dart';
import 'database_helper.dart';
import 'voice_alert_service.dart';
import 'voice_settings_page.dart';
import 'app_translations.dart';
import 'auth/auth_service.dart';
import 'auth/create_admin_page.dart';
import 'auth/login_page.dart';
import 'auth/user_management_page.dart';


import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';

import 'animals_page.dart';

void main() {
  runApp(const GuettGuiiApp());
}

const Color background = Color(0xFFF4F8F5);
const Color sidebarColor = Color(0xFF07543B);
const Color menuBackground = Color(0xFF001A12);
const Color menuActive = Color(0xFF087A50);
const Color menuText = Color(0xFFE8F0EC);
const Color cardColor = Color(0xFFFFFFFF);
const Color gold = Color(0xFF16803C);
const Color lightGold = Color(0xFF4CAF70);
const Color mutedText = Color(0xFF718078);

final ValueNotifier<String> appLanguageNotifier = ValueNotifier<String>(
  'Français',
);

class GuettGuiiApp extends StatefulWidget {
  const GuettGuiiApp({super.key});

  @override
  State<GuettGuiiApp> createState() => _GuettGuiiAppState();
}

class _GuettGuiiAppState extends State<GuettGuiiApp> {
  Future<void> loadAppLanguage() async {
    final prefs = await SharedPreferences.getInstance();

    appLanguageNotifier.value = prefs.getString('app_language') ?? 'Français';
  }

  @override
  void initState() {
    super.initState();
    loadAppLanguage();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguageNotifier,
      builder: (context, language, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Guett Guii Track',
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: background,
            fontFamily: 'Arial',
            colorScheme: const ColorScheme.light(
              primary: gold,
              surface: cardColor,
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startApp();
  }

  Future<void> _startApp() async {
    // Afficher le logo pendant 3 secondes.
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    try {
      // Vérifier si des comptes existent déjà.
      final hasUsers = await AuthService.instance.hasUsers();

      if (!mounted) return;

      // PREMIÈRE UTILISATION : créer le premier administrateur.
      if (!hasUsers) {
        final created = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (context) => const CreateAdminPage()),
        );

        if (!mounted) return;

        if (created != true) return;
      }

      // AFFICHER L'ÉCRAN DE CONNEXION.
      final authenticated = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );

      if (!mounted) return;

      // SI L'AUTHENTIFICATION RÉUSSIT, OUVRIR LE TABLEAU DE BORD.
      if (authenticated == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardPage()),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur au démarrage : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF153D25),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 420,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 25),
            const CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  bool get isAdmin => AuthService.instance.currentUser?['role'] == 'admin';

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;
  int? hoveredIndex;
  final AlertService alertService = AlertService();
  final VoiceAlertService voiceAlertService = VoiceAlertService();
  int totalAnimals = 0;
  int locatedAnimals = 0;
  int totalAlerts = 0;
  bool isLoadingStats = true;

  @override
  void dispose() {
    voiceAlertService.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    _loadDashboardStats();

    alertService.loadAlerts().then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _loadDashboardStats() async {
    final animals = await DatabaseHelper.instance.getAnimals();
    final alerts = await DatabaseHelper.instance.getAlerts();

    final located = animals.where((animal) {
      return animal['latitude'] != null && animal['longitude'] != null;
    }).length;

    if (!mounted) return;

    setState(() {
      totalAnimals = animals.length;
      locatedAnimals = located;
      totalAlerts = alerts.length;
      isLoadingStats = false;
    });
  }

  List<Map<String, dynamic>> get menuItems {
    final items = [
      {'icon': Icons.dashboard_rounded, 'title': 'dashboard'},
      {'icon': Icons.pets_rounded, 'title': 'animals'},
      {'icon': Icons.map_rounded, 'title': 'geolocation'},
      {'icon': Icons.notifications_active_rounded, 'title': 'alerts'},
      {'icon': Icons.settings_rounded, 'title': 'settings'},
      {'icon': Icons.record_voice_over, 'title': 'voice_alerts'},
    ];

    if (widget.isAdmin) {
      items.add({
        'icon': Icons.manage_accounts_rounded,
        'title': 'user_management',
      });
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;

    debugPrint('Largeur écran : $screenWidth');
    debugPrint('Mobile : $isMobile');
    debugPrint('Tablette : $isTablet');

    final Widget pageContent = selectedIndex == 1
        ? const AnimalsPage()
        : selectedIndex == 2
        ? GeolocationPage(
            alertService: alertService,
            voiceService: voiceAlertService,
          )
        : selectedIndex == 3
        ? AlertsPage(alertService: alertService)
        : selectedIndex == 4
        ? const SettingsPage()
        : selectedIndex == 5
        ? VoiceSettingsPage(voiceService: voiceAlertService)
        : selectedIndex == 6
        ? const UserManagementPage()
        : SingleChildScrollView(
            padding: EdgeInsets.all(
              isMobile
                  ? 12
                  : isTablet
                  ? 20
                  : 30,
            ),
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
                          style: TextStyle(color: mutedText, fontSize: 12),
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 600
                        ? 2
                        : constraints.maxWidth < 1024
                        ? 2
                        : 4;

                    const spacing = 12.0;
                    final cardWidth =
                        (constraints.maxWidth - (columns - 1) * spacing) /
                        columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: StatCard(
                            title: 'Animaux',
                            value: isLoadingStats
                                ? '...'
                                : totalAnimals.toString(),
                            subtitle: 'Effectif total',
                            icon: Icons.pets,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: StatCard(
                            title: 'Localisés',
                            value: isLoadingStats
                                ? '...'
                                : locatedAnimals.toString(),
                            subtitle: 'Position disponible',
                            icon: Icons.location_on,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: StatCard(
                            title: 'Alertes',
                            value: isLoadingStats
                                ? '...'
                                : totalAlerts.toString(),
                            subtitle: 'À examiner',
                            icon: Icons.warning_amber_rounded,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const StatCard(
                            title: 'Hors zone',
                            value: '—',
                            subtitle: 'Règle à définir',
                            icon: Icons.gps_off,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 28),

                // GRAPHIQUE ET ACTIVITE
                Flex(
                  direction: isMobile || isTablet
                      ? Axis.vertical
                      : Axis.horizontal,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: isMobile || isTablet ? 0 : 3,
                      child: Container(
                        height: 290,
                        width: double.infinity,
                        padding: EdgeInsets.all(
                          isMobile
                              ? 12
                              : isTablet
                              ? 16
                              : 22,
                        ),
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
                              style: TextStyle(color: mutedText, fontSize: 11),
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

                    SizedBox(
                      width: isMobile || isTablet ? 0 : 18,
                      height: isMobile || isTablet ? 16 : 0,
                    ),

                    Expanded(
                      flex: isMobile || isTablet ? 0 : 2,
                      child: Container(
                        height: 290,
                        width: double.infinity,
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
                            SizedBox(height: isMobile || isTablet ? 12 : 25),
                            Center(
                              child: SizedBox(
                                width: isMobile || isTablet ? 100 : 130,
                                height: isMobile || isTablet ? 100 : 130,
                                child: const CircularProgressIndicator(
                                  value: 0.94,
                                  strokeWidth: 13,
                                  backgroundColor: Color(0xFF353B49),
                                  valueColor: AlwaysStoppedAnimation(gold),
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile || isTablet ? 10 : 20),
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
                  padding: EdgeInsets.all(
                    isMobile
                        ? 14
                        : isTablet
                        ? 18
                        : 22,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            style: TextStyle(color: lightGold, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const AlertItem(
                        icon: Icons.warning_amber_rounded,
                        title: 'Déplacement inhabituel',
                        description: 'Un animal a quitté sa zone habituelle.',
                        time: 'Il y a 10 minutes',
                      ),
                      const Divider(color: Color(0xFF343A49)),
                      const AlertItem(
                        icon: Icons.battery_alert,
                        title: 'Batterie faible',
                        description: 'La puce de l’animal GG-024 est faible.',
                        time: 'Il y a 30 minutes',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

    return Scaffold(
      drawer: isMobile
          ? Drawer(
              backgroundColor: sidebarColor,
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 25),
                    const Text(
                      'GUETT GUII TRACK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Expanded(
                      child: ListView.builder(
                        itemCount: menuItems.length,
                        itemBuilder: (context, index) {
                          final item = menuItems[index];

                          return ListTile(
                            leading: Icon(item['icon'], color: Colors.white),
                            title: Text(
                              AppTranslations.translate(
                                item['title'],
                                appLanguageNotifier.value,
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                            selected: selectedIndex == index,
                            onTap: () {
                              setState(() {
                                selectedIndex = index;
                              });
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: Row(
        children: [
          // BARRE LATERALE
          if (!isMobile)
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
                  ValueListenableBuilder<String>(
                    valueListenable: appLanguageNotifier,
                    builder: (context, language, child) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(menuItems.length, (index) {
                          final item = menuItems[index];
                          final selected = selectedIndex == index;
                          final hovered = hoveredIndex == index;

                          return MouseRegion(
                            onEnter: (_) {
                              setState(() {
                                hoveredIndex = index;
                              });
                            },
                            onExit: (_) {
                              setState(() {
                                hoveredIndex = null;
                              });
                            },
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedIndex = index;
                                });

                                if (index == 0) {
                                  _loadDashboardStats();
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: (selected || hovered)
                                      ? menuActive
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item['icon'],
                                      color: menuText,
                                      size: 21,
                                    ),
                                    const SizedBox(width: 13),
                                    Text(
                                      AppTranslations.translate(
                                        item['title'],
                                        language,
                                      ),
                                      style: TextStyle(
                                        color: menuText,
                                        fontSize: selected || hovered ? 14 : 13,
                                        fontWeight: selected || hovered
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),

                  const Spacer(),

                  // PROFIL
                  Container(
                    margin: const EdgeInsets.all(15),
                    child: Material(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          final user = AuthService.instance.currentUser;

                          showDialog(
                            context: context,
                            builder: (dialogContext) {
                              return AlertDialog(
                                title: const Text('Mon profil'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Nom : ${user?['display_name'] ?? 'Non renseigné'}',
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Identifiant : @${user?['username'] ?? ''}',
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Rôle : ${user?['role'] ?? 'Inconnu'}',
                                    ),
                                    const SizedBox(height: 10),
                                    const Text('Statut : Compte actif'),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(dialogContext);
                                    },
                                    child: const Text('Fermer'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () async {
                                      Navigator.pop(dialogContext);

                                      await AuthService.instance.logout();

                                      if (!mounted) return;

                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const LoginPage(),
                                        ),
                                        (route) => false,
                                      );
                                    },
                                    child: const Text('Déconnexion'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: gold,
                                child: Icon(Icons.person, color: background),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AuthService.instance
                                              .currentUser?['display_name'] ??
                                          'Utilisateur',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      AuthService.instance
                                                  .currentUser?['role'] ==
                                              'admin'
                                          ? 'Administrateur'
                                          : AuthService.instance.currentUser?['role'] ==
                                                'agent'
                                          ? 'Agent'
                                          : 'Éleveur',
                                      style: TextStyle(
                                        color: mutedText,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_right, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // CONTENU PRINCIPAL
          Expanded(
            child: isMobile
                ? Column(
                    children: [
                      // Barre supérieure du téléphone
                      Container(
                        height: 55,
                        color: sidebarColor,
                        alignment: Alignment.centerLeft,
                        child: Builder(
                          builder: (context) => IconButton(
                            icon: const Icon(Icons.menu, color: Colors.white),
                            onPressed: () {
                              Scaffold.of(context).openDrawer();
                            },
                          ),
                        ),
                      ),

                      // Contenu de la page sélectionnée
                      Expanded(child: pageContent),
                    ],
                  )
                : pageContent,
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

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notificationsEnabled = true;
  bool voiceAlertsEnabled = true;
  String selectedLanguage = 'Français';
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      nameController.text = prefs.getString('breeder_name') ?? 'Éleveur';
      phoneController.text = prefs.getString('breeder_phone') ?? '';
      selectedLanguage = prefs.getString('app_language') ?? 'Français';
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> editProfile() async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Modifier mon profil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom de l’éleveur',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Numéro de téléphone',
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();

                await prefs.setString(
                  'breeder_name',
                  nameController.text.trim(),
                );

                await prefs.setString(
                  'breeder_phone',
                  phoneController.text.trim(),
                );

                if (!context.mounted) return;
                if (!mounted) return;

                Navigator.pop(context);

                setState(() {});

                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('Profil enregistré avec succès !'),
                    backgroundColor: Color(0xFF087443),
                  ),
                );
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF087443);
    const background = Color(0xFFF3F8F4);

    return Scaffold(
      backgroundColor: background,
      body: Padding(
        padding: const EdgeInsets.all(30),
        child: ListView(
          children: [
            const Text(
              'Paramètres',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Personnalisez votre expérience Guëtt Gui Track.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 30),

            _settingsCard(
              AppTranslations.translate('profile', appLanguageNotifier.value),
              Icons.person,
              [
                _settingsTile('Nom', nameController.text),
                _settingsTile('Rôle', 'Administrateur'),
                _settingsTile(
                  'Téléphone',
                  phoneController.text.isEmpty
                      ? 'Non renseigné'
                      : phoneController.text,
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: editProfile,
                    icon: const Icon(Icons.edit),
                    label: const Text('Modifier le profil'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF087443),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            ValueListenableBuilder<String>(
              valueListenable: appLanguageNotifier,
              builder: (context, language, child) {
                return _settingsCard(
                  AppTranslations.translate(
                    'notifications',
                    appLanguageNotifier.value,
                  ),
                  Icons.notifications_none,
                  [
                    SwitchListTile(
                      title: const Text('Notifications'),
                      subtitle: Text(
                        AppTranslations.translate(
                          'notifications_description',
                          appLanguageNotifier.value,
                        ),
                      ),
                      value: notificationsEnabled,
                      activeThumbColor: green,
                      onChanged: (value) {
                        setState(() => notificationsEnabled = value);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Alertes vocales'),
                      subtitle: const Text('Activer les messages vocaux'),
                      value: voiceAlertsEnabled,
                      activeThumbColor: green,
                      onChanged: (value) {
                        setState(() => voiceAlertsEnabled = value);
                      },
                    ),
                  ],
                );
              },
            ),

            _settingsCard(
              AppTranslations.translate('language', appLanguageNotifier.value),
              Icons.language,
              [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: DropdownButtonFormField<String>(
                    value: selectedLanguage,
                    decoration: const InputDecoration(
                      labelText: 'Choisir une langue',
                      prefixIcon: Icon(
                        Icons.translate,
                        color: Color(0xFF087443),
                      ),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Français',
                        child: Text('🇫🇷 Français'),
                      ),
                      DropdownMenuItem(
                        value: 'Wolof',
                        child: Text('🇸🇳 Wolof'),
                      ),
                      DropdownMenuItem(
                        value: 'Anglais',
                        child: Text('🇬🇧 Anglais'),
                      ),
                      DropdownMenuItem(
                        value: 'Arabe',
                        child: Text('🇸🇦 Arabe'),
                      ),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;

                      final prefs = await SharedPreferences.getInstance();

                      await prefs.setString('app_language', value);

                      setState(() {
                        selectedLanguage = value;
                        appLanguageNotifier.value = value;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),

            _settingsCard(
              AppTranslations.translate('about', appLanguageNotifier.value),
              Icons.info_outline,
              [
                _settingsTile('Application', 'Guëtt Gui Track'),
                _settingsTile('Version', '1.0.0'),
                _settingsTile('Description', 'Suivi intelligent du bétail'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingsCard(String title, IconData icon, List<Widget> children) {
    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF087443)),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 25),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _settingsTile(String title, String value) {
    return ListTile(
      title: Text(title),
      trailing: Text(value, style: const TextStyle(color: Color(0xFF087443))),
    );
  }
}
