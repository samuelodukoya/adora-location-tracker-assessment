import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'location_sample.dart';

class LocationLogStore {
  static const _fileName = 'adora_location_log.jsonl';

  Future<File> resolveFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$_fileName');
    if (!await file.exists()) {
      await file.create(recursive: true);
    }
    return file;
  }

  Future<String> resolvePath() async {
    return (await resolveFile()).path;
  }

  Future<void> append(LocationSample sample) async {
    final path = await resolvePath();
    await appendToPath(path, sample);
  }

  Future<List<LocationSample>> readRecent({int limit = 60}) async {
    final file = await resolveFile();
    final content = await file.readAsString();
    final lines = content
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
    final recent = lines.length > limit
        ? lines.sublist(lines.length - limit)
        : lines;

    return recent.reversed
        .map((line) {
          return LocationSample.fromJson(
            jsonDecode(line) as Map<String, dynamic>,
          );
        })
        .toList(growable: false);
  }

  Future<void> clear() async {
    final file = await resolveFile();
    await file.writeAsString('', flush: true);
  }

  static Future<void> appendToPath(String path, LocationSample sample) async {
    final file = File(path);
    if (!await file.exists()) {
      await file.create(recursive: true);
    }
    await file.writeAsString(
      '${sample.toJsonLine()}\n',
      mode: FileMode.append,
      flush: true,
    );
  }
}
