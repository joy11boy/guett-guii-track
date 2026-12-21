import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../database_helper.dart';

class AuthService {
  static final AuthService instance = AuthService._init();

  AuthService._init();

  // Nombre d'itérations pour sécuriser les mots de passe.
  static const int _iterations = 210000;

  // Utilisateur actuellement connecté.
  Map<String, dynamic>? _currentUser;

  Map<String, dynamic>? get currentUser => _currentUser;

  // Générer un sel aléatoire.
  List<int> _generateSalt() {
    final random = Random.secure();

    return List.generate(16, (_) => random.nextInt(256));
  }

  // Dérivation du mot de passe avec PBKDF2-HMAC-SHA256.
  List<int> _derivePassword(String password, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(password));

    final saltWithBlock = [...salt, 0, 0, 0, 1];

    var u = hmac.convert(saltWithBlock).bytes;
    var result = List<int>.from(u);

    for (int i = 1; i < _iterations; i++) {
      u = hmac.convert(u).bytes;

      for (int j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }

    return result;
  }

  // Vérifier si un compte administrateur existe.
  Future<bool> hasUsers() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM users');

    return (result.first['total'] as int) > 0;
  }

  // Créer le premier administrateur.
  Future<int> createFirstAdmin({
    required String username,
    required String displayName,
    required String password,
  }) async {
    final db = await DatabaseHelper.instance.database;

    return await db.transaction((txn) async {
      final result = await txn.rawQuery('SELECT COUNT(*) AS total FROM users');

      final total = result.first['total'] as int;

      if (total > 0) {
        throw Exception('Un compte existe déjà. Création initiale refusée.');
      }

      final salt = _generateSalt();
      final hash = _derivePassword(password, salt);

      return await txn.insert('users', {
        'username': username.trim(),
        'display_name': displayName.trim(),
        'password_hash': base64Encode(hash),
        'password_salt': base64Encode(salt),
        'role': 'admin',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // Connecter un utilisateur.
  Future<Map<String, dynamic>?> login({
    required String username,
    required String password,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final users = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username.trim()],
      limit: 1,
    );

    if (users.isEmpty) {
      return null;
    }

    final user = users.first;

    if (user['is_active'] != 1) {
      return null;
    }

    final salt = base64Decode(user['password_salt'] as String);

    final storedHash = base64Decode(user['password_hash'] as String);

    final enteredHash = _derivePassword(password, salt);

    // Comparaison sans arrêt au premier octet différent.
    var difference = 0;

    for (int i = 0; i < storedHash.length; i++) {
      difference |= storedHash[i] ^ enteredHash[i];
    }

    if (difference != 0) {
      return null;
    }

    _currentUser = Map<String, dynamic>.from(user);

    return _currentUser;
  }

  // Vérifier que l'utilisateur connecté est administrateur.
  void _requireAdmin() {
    if (_currentUser == null || _currentUser!['role'] != 'admin') {
      throw Exception(
        'Accès refusé : seuls les administrateurs peuvent effectuer cette opération.',
      );
    }
  }

  // CRÉER UN COMPTE AGENT OU ÉLEVEUR.
  Future<int> createUser({
    required String username,
    required String displayName,
    required String password,
    required String role,
  }) async {
    _requireAdmin();

    if (!['agent', 'eleveur'].contains(role)) {
      throw Exception('Rôle invalide.');
    }

    if (username.trim().isEmpty || displayName.trim().isEmpty) {
      throw Exception('Tous les champs obligatoires doivent être remplis.');
    }

    if (password.length < 12) {
      throw Exception('Le mot de passe doit contenir au moins 12 caractères.');
    }

    final db = await DatabaseHelper.instance.database;

    final existing = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username.trim()],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Ce nom d’utilisateur existe déjà.');
    }

    final salt = _generateSalt();
    final hash = _derivePassword(password, salt);

    return await db.insert('users', {
      'username': username.trim(),
      'display_name': displayName.trim(),
      'password_hash': base64Encode(hash),
      'password_salt': base64Encode(salt),
      'role': role,
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // RÉCUPÉRER LA LISTE DES UTILISATEURS.
  Future<List<Map<String, dynamic>>> getUsers() async {
    _requireAdmin();

    final db = await DatabaseHelper.instance.database;

    return await db.query(
      'users',
      columns: [
        'id',
        'username',
        'display_name',
        'role',
        'is_active',
        'created_at',
      ],
      orderBy: 'created_at DESC',
    );
  }

  // MODIFIER LES INFORMATIONS D'UN UTILISATEUR.
  Future<int> updateUser({
    required int id,
    required String username,
    required String displayName,
    required String role,
  }) async {
    _requireAdmin();

    if (!['admin', 'agent', 'eleveur'].contains(role)) {
      throw Exception('Rôle invalide.');
    }

    if (username.trim().isEmpty || displayName.trim().isEmpty) {
      throw Exception('Les champs ne peuvent pas être vides.');
    }

    final db = await DatabaseHelper.instance.database;

    final targetUsers = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (targetUsers.isEmpty) {
      throw Exception('Utilisateur introuvable.');
    }

    final target = targetUsers.first;

    if (target['role'] == 'admin' && role != 'admin') {
      final admins = await db.rawQuery('''
        SELECT COUNT(*) AS total
        FROM users
        WHERE role = 'admin' AND is_active = 1
      ''');

      if ((admins.first['total'] as int) <= 1 && target['is_active'] == 1) {
        throw Exception(
          'Impossible de retirer le rôle du dernier administrateur actif.',
        );
      }
    }

    final existing = await db.query(
      'users',
      where: 'username = ? AND id != ?',
      whereArgs: [username.trim(), id],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Ce nom d’utilisateur est déjà utilisé.');
    }

    return await db.update(
      'users',
      {
        'username': username.trim(),
        'display_name': displayName.trim(),
        'role': role,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ACTIVER OU DÉSACTIVER UN COMPTE.
  Future<int> setUserActive({required int id, required bool active}) async {
    _requireAdmin();

    if (_currentUser!['id'] == id && !active) {
      throw Exception('Vous ne pouvez pas désactiver votre propre compte.');
    }

    final db = await DatabaseHelper.instance.database;

    final targetUsers = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (targetUsers.isEmpty) {
      throw Exception('Utilisateur introuvable.');
    }

    final target = targetUsers.first;

    // Empêcher la désactivation du dernier administrateur actif.
    if (!active && target['role'] == 'admin' && target['is_active'] == 1) {
      final admins = await db.rawQuery('''
        SELECT COUNT(*) AS total
        FROM users
        WHERE role = 'admin' AND is_active = 1
      ''');

      if ((admins.first['total'] as int) <= 1) {
        throw Exception(
          'Impossible de désactiver le dernier administrateur actif.',
        );
      }
    }

    return await db.update(
      'users',
      {'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // RÉINITIALISER LE MOT DE PASSE D'UN UTILISATEUR.
  Future<int> resetPassword({
    required int id,
    required String newPassword,
  }) async {
    _requireAdmin();

    if (newPassword.length < 12) {
      throw Exception(
        'Le nouveau mot de passe doit contenir au moins 12 caractères.',
      );
    }

    final db = await DatabaseHelper.instance.database;

    final salt = _generateSalt();
    final hash = _derivePassword(newPassword, salt);

    return await db.update(
      'users',
      {
        'password_hash': base64Encode(hash),
        'password_salt': base64Encode(salt),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Déconnexion.
  Future<void> logout() async {
    _currentUser = null;
  }
}
