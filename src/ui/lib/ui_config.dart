import 'dart:convert';
import 'dart:io';

import 'connect.dart';
class UiConfig {
  final bool isFirstRun;
  final Map<String, String> models;

  const UiConfig({required this.isFirstRun, this.models = const {}});

  factory UiConfig.fromJson(Map<String, dynamic> json) {
    final modelsJson = json['models'];
    final models = <String, String>{};
    if (modelsJson is Map) {
      modelsJson.forEach((key, value) {
        if (value is String) {
          models[key.toString()] = value;
        }
      });
    }
    return UiConfig(
      isFirstRun: json['first_run'] != false,
      models: models,
    );
  }

  Map<String, dynamic> toJson() => {
        'first_run': isFirstRun,
        'models': models,
      };

  static String get _configPath {
    final root = findProjectRoot();
    if (root != null) {
      return '$root${Platform.pathSeparator}ui_config.json';
    }
    return '${Directory.current.path}${Platform.pathSeparator}ui_config.json';
  }

  static Future<UiConfig> load() async {
    try {
      final file = File(_configPath);
      if (!await file.exists()) {
        return const UiConfig(isFirstRun: true);
      }
      final json = jsonDecode(await file.readAsString(encoding: utf8));
      if (json is Map<String, dynamic>) {
        return UiConfig.fromJson(json);
      }
      return const UiConfig(isFirstRun: true);
    } catch (_) {
      return const UiConfig(isFirstRun: true);
    }
  }

  /// 写入已选择的模型名称，并把 first_run 置为 false。
  static Future<void> saveModels(Map<String, String> models) async {
    final config = UiConfig(isFirstRun: false, models: models);
    final file = File(_configPath);
    await file.writeAsString(
      JsonEncoder.withIndent('  ').convert(config.toJson()),
      encoding: utf8,
    );
  }
}
