import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

enum WzMemoryPalette { afterHours, daylight, stillness }

extension WzMemoryPaletteLabel on WzMemoryPalette {
  String get label => switch (this) {
        WzMemoryPalette.afterHours => 'After hours',
        WzMemoryPalette.daylight => 'Daylight',
        WzMemoryPalette.stillness => 'Stillness',
      };
}

/// Only explicitly supplied text and a chosen track label are stored.
class WzMemoryTape {
  const WzMemoryTape({
    required this.id,
    required this.createdAtMs,
    required this.title,
    required this.note,
    required this.palette,
    this.trackTitle,
    this.artist,
  });

  final String id;
  final int createdAtMs;
  final String title;
  final String note;
  final WzMemoryPalette palette;
  final String? trackTitle;
  final String? artist;

  factory WzMemoryTape.create({
    required String title,
    required String note,
    required WzMemoryPalette palette,
    String? trackTitle,
    String? artist,
    DateTime? now,
  }) {
    final date = now ?? DateTime.now();
    final random =
        Random.secure().nextInt(1 << 32).toRadixString(16).padLeft(8, '0');
    return WzMemoryTape.fromJson({
      'id': '${date.millisecondsSinceEpoch}-$random',
      'createdAtMs': date.millisecondsSinceEpoch,
      'title': title.trim(),
      'note': note.trim(),
      'palette': palette.name,
      'trackTitle': trackTitle?.trim(),
      'artist': artist?.trim(),
    });
  }

  factory WzMemoryTape.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final time = data['createdAtMs'];
    final title = data['title'];
    final note = data['note'];
    if (id is! String ||
        !RegExp(r'^[0-9]{1,16}-[0-9a-f]{8}$').hasMatch(id) ||
        time is! int ||
        time < 0 ||
        time > 8640000000000000 ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > 180 ||
        note is! String ||
        note.length > 1600) {
      throw const FormatException('Invalid memory tape.');
    }
    final palette = WzMemoryPalette.values.byName(data['palette'] as String);
    String? text(Object? value) {
      if (value == null) return null;
      if (value is! String || value.length > 300) {
        throw const FormatException('Invalid track label.');
      }
      return value.trim().isEmpty ? null : value.trim();
    }

    final track = text(data['trackTitle']);
    return WzMemoryTape(
        id: id,
        createdAtMs: time,
        title: title.trim(),
        note: note,
        palette: palette,
        trackTitle: track,
        artist: track == null ? null : text(data['artist']));
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'createdAtMs': createdAtMs,
        'title': title,
        'note': note,
        'palette': palette.name,
        'trackTitle': trackTitle,
        'artist': artist,
      };

  String get dateLabel {
    final date = DateTime.fromMillisecondsSinceEpoch(createdAtMs).toLocal();
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }

  /// Private note, URLs and source paths deliberately never enter a caption.
  String get publicCaption => [
        '198X / THE NIGHT WE NEVER LIVED',
        title,
        '${palette.label} / $dateLabel',
        if (trackTitle != null)
          [trackTitle!, if (artist != null) artist!].join(' / '),
        'A memory made now. WaveZero.',
      ].join('\n');
}

/// Bounded local archive; corrupt data is never silently replaced.
class WzMemoryTapesStore {
  const WzMemoryTapesStore();
  static const key = 'wavezero.198x.memory_tapes.v1';
  static const maxTapes = 60;

  Future<List<WzMemoryTape>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final parsed = jsonDecode(raw);
    if (parsed is! List || parsed.length > maxTapes) {
      throw const FormatException('Invalid memory archive.');
    }
    final tapes = parsed
        .map((e) => WzMemoryTape.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (tapes.map((t) => t.id).toSet().length != tapes.length) {
      throw const FormatException('Duplicate memory tapes.');
    }
    return tapes;
  }

  Future<List<WzMemoryTape>> add(WzMemoryTape tape) async {
    final tapes = await load();
    if (tapes.length >= maxTapes) throw StateError('Archive full.');
    if (tapes.any((t) => t.id == tape.id)) throw StateError('Duplicate tape.');
    final next = [WzMemoryTape.fromJson(tape.toJson()), ...tapes];
    await _save(next);
    return next;
  }

  Future<List<WzMemoryTape>> remove(String id) async {
    final tapes = await load();
    final next = tapes.where((t) => t.id != id).toList();
    await _save(next);
    return next;
  }

  Future<void> _save(List<WzMemoryTape> tapes) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
        key, jsonEncode(tapes.map((t) => t.toJson()).toList()));
    if (!ok) {
      // SharedPreferences may update its in-process cache before disk acknowledgement.
      await prefs.reload();
      throw StateError('Memory archive was not saved.');
    }
  }
}
