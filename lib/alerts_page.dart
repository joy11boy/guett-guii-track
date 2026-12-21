import 'package:flutter/material.dart';


import 'alert_service.dart';

class AlertsPage extends StatefulWidget {
  final AlertService alertService;

  const AlertsPage({super.key, required this.alertService});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  @override
  Widget build(BuildContext context) {
    final alerts = widget.alertService.alerts.reversed.toList();

    const background = Color(0xFFF4F8F5);
    const green = Color(0xFF16803C);
    const cardColor = Colors.white;
    const muted = Color(0xFF718078);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Mes alertes',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF14532D),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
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

          alerts.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune alerte pour le moment.',
                    style: TextStyle(color: muted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) {
                    final alert = alerts[index];
                    final isExit = alert.type.contains('Sortie');

                    return Card(
                      color: cardColor,
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      child: ListTile(
                        leading: Icon(
                          isExit ? Icons.warning_amber : Icons.check_circle,
                          color: isExit ? Colors.red : green,
                          size: 32,
                        ),
                        title: Text(
                          alert.animalName,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 5),
                            Text(
                              alert.type,
                              style: const TextStyle(color: muted),
                            ),
                            Text(
                              'Date : ${alert.date}',
                              style: const TextStyle(color: muted),
                            ),
                            Text(
                              'Position : ${alert.latitude}, ${alert.longitude}',
                              style: const TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
