import 'dart:convert';

import 'package:flutter/services.dart';

/// A timed segment within a prayer's audio.
///
/// Each [segment] is one phrase that maps to a portion of the audio.
/// The [start] and [end] are in seconds.
class AudioSegment {
  final String id;
  final String text;
  final double start;
  final double end;

  const AudioSegment({
    required this.id,
    required this.text,
    required this.start,
    required this.end,
  });

  factory AudioSegment.fromJson(Map<String, dynamic> json) {
    return AudioSegment(
      id: json['id'] as String,
      text: json['text'] as String,
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
    );
  }
}

/// Timing data for a prayer's audio file.
class AudioTiming {
  final String audioFile;
  final double duration;
  final List<AudioSegment> segments;

  const AudioTiming({
    required this.audioFile,
    required this.duration,
    required this.segments,
  });

  factory AudioTiming.fromJson(Map<String, dynamic> json) {
    return AudioTiming(
      audioFile: json['audioFile'] as String,
      duration: (json['duration'] as num).toDouble(),
      segments: (json['segments'] as List)
          .map((s) => AudioSegment.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Returns the index of the segment that contains [positionMs] (milliseconds),
  /// or -1 if none does.
  int segmentIndexAt(double positionMs) {
    final sec = positionMs / 1000;
    for (int i = 0; i < segments.length; i++) {
      if (sec >= segments[i].start && sec < segments[i].end) {
        return i;
      }
    }
    return -1;
  }
}

/// Loads timing data for prayers from the `assets/timings/` directory.
class TimingService {
  /// Derives the timing asset path for a prayer based on its `audiopath`.
  ///
  /// Example:
  ///   audiopath = "assets/audio/twi/twi_prayers/Nnianim_Wamanehunu.mp3"
  ///       →  "assets/timings/Nnianim_Wamanehunu.json"
  static String? timingAssetPath(String? audiopath) {
    if (audiopath == null || audiopath.isEmpty) return null;
    final filename = audiopath.split('/').last.replaceAll('.mp3', '');
    return 'assets/timings/$filename.json';
  }

  /// Loads [AudioTiming] for a prayer, or returns null if no timing file exists.
  static Future<AudioTiming?> loadTiming(String? audiopath) async {
    final path = timingAssetPath(audiopath);
    if (path == null) return null;

    try {
      final json = await rootBundle.loadString(path);
      return AudioTiming.fromJson(jsonDecode(json));
    } catch (_) {
      return null;
    }
  }
}
