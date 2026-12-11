import 'package:flutter/services.dart';

/// Android's document picker asks the person to choose the destination.
class WzMemoryCoverExport {
  const WzMemoryCoverExport(
      {this.channel = const MethodChannel('wavezero/playlist_files')});
  final MethodChannel channel;

  Future<bool> save(Uint8List png, String tapeId) async {
    if (png.isEmpty || png.length > 8 * 1024 * 1024) {
      throw ArgumentError('Invalid cover size.');
    }
    final result = await channel.invokeMapMethod<String, Object?>(
        'exportMemoryCover', {'fileName': '198X-$tapeId.png', 'bytes': png});
    return result?['uri'] is String && (result!['uri'] as String).isNotEmpty;
  }
}
