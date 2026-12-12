import 'package:conquest/core/utils/tracking_utils.dart';
import 'package:latlong2/latlong.dart';

class GpsPoint {
  final double lat;
  final double lng;

  const GpsPoint({required this.lat, required this.lng});

  LatLng toLatLng() => LatLng(lat, lng);

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};

  factory GpsPoint.fromJson(Map<String, dynamic> json) => GpsPoint(
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
  );
}

class GpsSession {
  final int? localId;
  final int? backendId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<GpsPoint> points;
  final double distanceKm;
  final double furthestDistanceKm;
  final int movingSeconds;
  final int steps;
  final double elevationGain;
  final double elevationLoss;

  const GpsSession({
    this.localId,
    this.backendId,
    required this.startedAt,
    this.endedAt,
    required this.points,
    required this.distanceKm,
    this.furthestDistanceKm = 0,
    this.movingSeconds = 0,
    this.steps = 0,
    this.elevationGain = 0,
    this.elevationLoss = 0,
  });

  GpsSession copyWith({
    int? localId,
    int? backendId,
    DateTime? startedAt,
    DateTime? endedAt,
    List<GpsPoint>? points,
    double? distanceKm,
    double? furthestDistanceKm,
    int? movingSeconds,
    int? steps,
    double? elevationGain,
    double? elevationLoss,
  }) {
    return GpsSession(
      localId: localId ?? this.localId,
      backendId: backendId ?? this.backendId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      points: points ?? this.points,
      distanceKm: distanceKm ?? this.distanceKm,
      furthestDistanceKm: furthestDistanceKm ?? this.furthestDistanceKm,
      movingSeconds: movingSeconds ?? this.movingSeconds,
      steps: steps ?? this.steps,
      elevationGain: elevationGain ?? this.elevationGain,
      elevationLoss: elevationLoss ?? this.elevationLoss,
    );
  }

  Duration get duration {
    if (endedAt == null) return Duration.zero;
    return endedAt!.difference(startedAt);
  }

  String get speedString {
    if (duration.inSeconds == 0) return '0.0';
    final hours = duration.inSeconds / 3600;
    return (distanceKm / hours).toStringAsFixed(1);
  }

  String get paceString {
    final secs = movingSeconds > 0 ? movingSeconds : duration.inSeconds;
    return TrackingUtils.paceString(distanceKm, secs);
  }

  List<LatLng> get latLngs => points.map((p) => p.toLatLng()).toList();

  Map<String, dynamic> toJson() => {
    'started_at': startedAt.toIso8601String(),
    'ended_at': endedAt?.toIso8601String(),
    'points': points.map((p) => p.toJson()).toList(),
    'distance': distanceKm * 1000,
    'furthest_distance': furthestDistanceKm * 1000,
    'moving_seconds': movingSeconds,
    'steps': steps,
    'elevation_gain': elevationGain,
    'elevation_loss': elevationLoss,
  };

  factory GpsSession.fromJson(Map<String, dynamic> json) => GpsSession(
    backendId: json['id'] as int?,
    startedAt: DateTime.parse(json['started_at'] as String),
    endedAt: json['ended_at'] != null
        ? DateTime.parse(json['ended_at'] as String)
        : null,
    points: (json['points'] as List)
        .map((p) => GpsPoint.fromJson(p as Map<String, dynamic>))
        .toList(),
    distanceKm: (json['distance'] as num).toDouble() / 1000,
    furthestDistanceKm:
        ((json['furthest_distance'] as num?)?.toDouble() ?? 0.0) / 1000,
    movingSeconds: (json['moving_seconds'] as num?)?.toInt() ?? 0,
    steps: (json['steps'] as num?)?.toInt() ?? 0,
    elevationGain: (json['elevation_gain'] as num?)?.toDouble() ?? 0.0,
    elevationLoss: (json['elevation_loss'] as num?)?.toDouble() ?? 0.0,
  );
}

class GpsLog {
  final DateTime date;
  final List<GpsSession> sessions;

  const GpsLog({required this.date, required this.sessions});
}
