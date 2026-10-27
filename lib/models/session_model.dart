import 'dart:convert';
import '../services/bluetooth_service.dart';

class SessionVitalSnapshot {
  final DateTime timestamp;
  final List<String> vitals;
  final List<String> extras;

  SessionVitalSnapshot({
    required this.timestamp,
    required this.vitals,
    required this.extras,
  });

  Map<String, dynamic> toMap() => {
        't': timestamp.toIso8601String(),
        'v': vitals,
        'e': extras,
      };

  factory SessionVitalSnapshot.fromMap(Map<String, dynamic> map) {
    return SessionVitalSnapshot(
      timestamp: DateTime.tryParse(map['t']?.toString() ?? '') ?? DateTime.now(),
      vitals: (map['v'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      extras: (map['e'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}

class RecordedSession {
  final int? id;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final List<LivePoint> graphData;
  final List<SessionVitalSnapshot> vitalsHistory;

  RecordedSession({
    this.id,
    required this.title,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.graphData,
    required this.vitalsHistory,
  });

  Map<String, dynamic> toMap() {
    final graphJson = jsonEncode(
      graphData
          .map((p) => {
                't': p.time.toIso8601String(),
                'v': p.value,
              })
          .toList(),
    );

    final vitalsJson = jsonEncode(
      vitalsHistory.map((s) => s.toMap()).toList(),
    );

    return {
      if (id != null) 'id': id,
      'title': title,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration_seconds': durationSeconds,
      'graph_data': graphJson,
      'vitals_data': vitalsJson,
    };
  }

  factory RecordedSession.fromMap(Map<String, dynamic> map) {
    List<LivePoint> points = [];
    try {
      final rawGraph = map['graph_data'];
      if (rawGraph != null && rawGraph is String && rawGraph.isNotEmpty) {
        final List decoded = jsonDecode(rawGraph);
        points = decoded.map((item) {
          final t = DateTime.tryParse(item['t']?.toString() ?? '') ?? DateTime.now();
          final v = (item['v'] as num?)?.toDouble() ?? 0.0;
          return LivePoint(t, v);
        }).toList();
      }
    } catch (_) {}

    List<SessionVitalSnapshot> vitalsList = [];
    try {
      final rawVitals = map['vitals_data'];
      if (rawVitals != null && rawVitals is String && rawVitals.isNotEmpty) {
        final List decoded = jsonDecode(rawVitals);
        vitalsList = decoded
            .map((item) =>
                SessionVitalSnapshot.fromMap(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    return RecordedSession(
      id: map['id'] as int?,
      title: map['title'] as String? ?? 'Recorded Session',
      startTime:
          DateTime.tryParse(map['start_time']?.toString() ?? '') ?? DateTime.now(),
      endTime:
          DateTime.tryParse(map['end_time']?.toString() ?? '') ?? DateTime.now(),
      durationSeconds: map['duration_seconds'] as int? ?? 0,
      graphData: points,
      vitalsHistory: vitalsList,
    );
  }

  RecordedSession copyWith({
    int? id,
    String? title,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    List<LivePoint>? graphData,
    List<SessionVitalSnapshot>? vitalsHistory,
  }) {
    return RecordedSession(
      id: id ?? this.id,
      title: title ?? this.title,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      graphData: graphData ?? this.graphData,
      vitalsHistory: vitalsHistory ?? this.vitalsHistory,
    );
  }
}

