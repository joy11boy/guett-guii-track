class AppTranslations {
  static const Map<String, Map<String, String>> translations = {
    'Français': {
      'dashboard': 'Tableau de bord',
      'animals': 'Mes animaux',
      'geolocation': 'Géolocalisation',
      'alerts': 'Alertes',
      'settings': 'Paramètres',
      'voice_alerts': 'Alertes vocales',
      'enable_voice_alerts': 'Activer les alertes vocales',
      'profile': 'Profil éleveur',
      'notifications': 'Notifications',
      'notifications_description': 'Recevoir les alertes du troupeau',
      'language': 'Langue de l’application',
      'about': 'À propos',
    },

    'Wolof': {
      'dashboard': 'Tablo bor',
      'animals': 'Samay mala',
      'geolocation': 'Barab yi',
      'alerts': 'Yëgley',
      'settings': 'Tànneef yi',
      'voice_alerts': 'Yëgley baat',
      'enable_voice_alerts': 'Suqali yëgle baat yi',
      'profile': 'Xibaaru sàmm bi',
      'notifications': 'Yëgle yi',
      'notifications_description': 'Jot yëgle yi ci jur gi',
      'language': 'Làkk wi',
      'about': 'Ci mbirum',
    },

    'Anglais': {
      'dashboard': 'Dashboard',
      'animals': 'My animals',
      'geolocation': 'Geolocation',
      'alerts': 'Alerts',
      'settings': 'Settings',
      'voice_alerts': 'Voice alerts',
      'enable_voice_alerts': 'Enable voice alerts',
      'profile': 'Breeder profile',
      'notifications': 'Notifications',
      'notifications_description': 'Receive herd alerts',
      'language': 'Application language',
      'about': 'About',
    },

    'Arabe': {
      'dashboard': 'لوحة التحكم',
      'animals': 'حيواناتي',
      'geolocation': 'تحديد الموقع',
      'alerts': 'التنبيهات',
      'settings': 'الإعدادات',
      'voice_alerts': 'التنبيهات الصوتية',
      'enable_voice_alerts': 'تفعيل التنبيهات الصوتية',
      'profile': 'ملف المربي',
      'notifications': 'الإشعارات',
      'notifications_description': 'تلقي تنبيهات القطيع',
      'language': 'لغة التطبيق',
      'about': 'حول التطبيق',
    },
  };

  static String translate(String key, String language) {
    return translations[language]?[key] ??
        translations['Français']?[key] ??
        key;
  }
}
