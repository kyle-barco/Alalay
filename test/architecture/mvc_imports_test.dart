import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the MVC import rules from the project brief, so a violation
/// fails `flutter test` instead of waiting for code review.
void main() {
  final widgetImports = RegExp(
    r'''import\s+['"]package:flutter/(material|widgets|cupertino)\.dart['"]''',
  );
  final sqfliteImport = RegExp(r'''import\s+['"]package:sqflite''');

  List<File> dartFiles(String dir) => Directory(dir).existsSync()
      ? Directory(dir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .toList()
      : <File>[];

  void expectNone(String dir, RegExp pattern, String rule) {
    for (final file in dartFiles(dir)) {
      final source = file.readAsStringSync();
      expect(pattern.hasMatch(source), isFalse, reason: '${file.path}: $rule');
    }
  }

  test('Model code (models, repositories, services) imports no widgets', () {
    for (final dir in ['lib/models', 'lib/repositories', 'lib/services']) {
      expectNone(dir, widgetImports, 'Model code must not import widgets');
    }
  });

  test('models are pure Dart', () {
    expectNone(
      'lib/models',
      RegExp(r'''import\s+['"]package:(flutter|sqflite)'''),
      'Entities must not import Flutter or sqflite',
    );
  });

  test('controllers import neither widgets nor sqflite', () {
    expectNone('lib/controllers', widgetImports, 'No widgets in controllers');
    expectNone('lib/controllers', sqfliteImport, 'No SQL in controllers');
  });

  test('views never touch SQL, repositories or services directly', () {
    expectNone('lib/views', sqfliteImport, 'No SQL in views');
    expectNone(
      'lib/views',
      RegExp(r'''import\s+['"][./]*(repositories|services)/'''),
      'Views talk to controllers only',
    );
  });

  RegExp importsFrom(List<String> layers) =>
      RegExp('''import\\s+['"][^'"]*\\b(${layers.join('|')})/''');

  test('layers only import downward (CLAUDE.md rules)', () {
    final rules = {
      'lib/models': ['services', 'repositories', 'controllers', 'views'],
      'lib/services': ['repositories', 'controllers', 'views'],
      'lib/repositories': ['controllers', 'views'],
      'lib/controllers': ['views'],
    };
    rules.forEach((dir, forbidden) {
      for (final file in dartFiles(dir)) {
        final path = file.path.replaceAll(r'\', '/');
        // Repositories may use the database, Clock and pure nlp helpers.
        final source = file.readAsStringSync();
        expect(
          importsFrom(forbidden).hasMatch(source),
          isFalse,
          reason: '$path imports a forbidden layer ($forbidden)',
        );
      }
    });
  });

  test('only repositories and the database service run SQL', () {
    final allowed = ['lib/repositories', 'lib/services/database'];
    for (final file in dartFiles('lib')) {
      final path = file.path.replaceAll(r'\', '/');
      if (allowed.any(path.startsWith)) continue;
      expect(
        sqfliteImport.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: '$path imports sqflite',
      );
    }
  });
}
