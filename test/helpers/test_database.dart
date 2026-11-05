import 'package:drift/native.dart';
import 'package:tadbiri/core/database/app_database.dart';

/// Base de donnees en memoire pour les tests : schema complet cree et donnees de
/// reference amorcees, sans toucher au disque de la machine.
AppDatabase createTestDatabase() => AppDatabase(NativeDatabase.memory());
