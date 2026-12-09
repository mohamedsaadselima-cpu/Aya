import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// A breadcrumb per startup step, appended to a file in the app's documents
/// directory and flushed on every line, and repeated to logcat.
///
/// A launch that hangs leaves the last step without its matching end line,
/// which is the whole diagnosis: a stuck app can produce no other evidence.
/// Nothing here may throw or block startup; a log that fails is a log that
/// fails, and the app carries on.
class StartupLog {
  StartupLog._();

  static const String fileName = 'startup_log.txt';

  static final Stopwatch _clock = Stopwatch()..start();
  static final List<String> _lines = <String>[];
  static File? _file;
  static bool _resolved = false;
  static String _lastStep = 'بدء التشغيل';

  /// Resolves the log file once, then writes the lines gathered so far.
  /// Called as the first thing startup does, so every later write is file I/O
  /// only and never another platform-channel call.
  static Future<void> start() async {
    _lines.clear();
    await write('startup.begin');
    try {
      final dir = await getApplicationDocumentsDirectory();
      _file = File('${dir.path}/$fileName');
      _resolved = true;
      await _flush();
    } catch (e) {
      await write('startup.no-file $e');
    }
  }

  static Future<void> write(String step) async {
    final line =
        '${DateTime.now().toIso8601String()} +${_clock.elapsedMilliseconds}ms $step';
    _lines.add(line);
    if (!step.startsWith('heartbeat')) _lastStep = step;
    debugPrint('AYA-STARTUP $line');
    if (_resolved) await _flush();
  }

  static Future<void> _flush() async {
    final file = _file;
    if (file == null) return;
    try {
      await file.writeAsString('${_lines.join('\n')}\n', flush: true);
    } catch (_) {}
  }

  /// A synchronous line, for the places that must leave a mark before a call
  /// that may never return: initState, a first build, a navigation. A stalled
  /// app cannot flush an awaited write, so these write straight to the file.
  static void mark(String step) {
    final line =
        '${DateTime.now().toIso8601String()} +${_clock.elapsedMilliseconds}ms $step';
    _lines.add(line);
    if (!step.startsWith('heartbeat')) _lastStep = step;
    debugPrint('AYA-STARTUP $line');
    try {
      _file?.writeAsStringSync('${_lines.join('\n')}\n', flush: true);
    } catch (_) {}
  }

  /// The last step written, for showing on the splash. Heartbeats do not
  /// count: they say the app is alive, not where it is.
  static String get lastLine => _lastStep;

  /// The last [n] lines, newest last, for the panel on the splash.
  static List<String> tail(int n) =>
      _lines.length <= n ? List<String>.from(_lines) : _lines.sublist(_lines.length - n);

  /// What is in memory right now, whether or not a file could be written.
  static String snapshot() => _lines.join('\n');

  /// The file as it stands on disk, falling back to memory.
  static Future<String> readFile() async {
    try {
      final file = _file;
      if (file != null && await file.exists()) {
        return await file.readAsString();
      }
    } catch (_) {}
    return snapshot();
  }
}
