import 'package:flutter/foundation.dart';

enum RobotMode { manual, scout, guard }

enum AlertLevel { warning, danger }

class RobotAlert {
  final String message;
  final AlertLevel level;
  final String direction;
  final double distance;
  final DateTime timestamp;
  final String? photoUrl;

  RobotAlert({
    required this.message,
    required this.level,
    required this.direction,
    required this.distance,
    required this.timestamp,
    this.photoUrl,
  });
}

class RobotState extends ChangeNotifier {
  RobotMode _mode = RobotMode.manual;
  bool _connected = false;
  double _distance = -1;
  double _scanAngle = 90;
  bool _presence = false;
  bool _motion = false;
  double _ld2420Distance = -1;
  final List<RobotAlert> _alerts = [];
  RobotAlert? _latestAlert;

  RobotMode get mode => _mode;
  bool get connected => _connected;
  double get distance => _distance;
  double get scanAngle => _scanAngle;
  bool get presence => _presence;
  bool get motion => _motion;
  double get ld2420Distance => _ld2420Distance;
  List<RobotAlert> get alerts => List.unmodifiable(_alerts);
  RobotAlert? get latestAlert => _latestAlert;

  void setMode(RobotMode mode) {
    _mode = mode;
    notifyListeners();
  }

  void setConnected(bool value) {
    _connected = value;
    notifyListeners();
  }

  void updateSensorData({
    double? distance,
    double? scanAngle,
    bool? presence,
    bool? motion,
    double? ld2420Distance,
  }) {
    if (distance != null) _distance = distance;
    if (scanAngle != null) _scanAngle = scanAngle;
    if (ld2420Distance != null) _ld2420Distance = ld2420Distance;
    if (presence != null) _presence = presence;
    if (motion != null) _motion = motion;
    notifyListeners();
  }

  void addAlert(RobotAlert alert) {
    _alerts.insert(0, alert);
    _latestAlert = alert;
    if (_alerts.length > 100) _alerts.removeLast();
    notifyListeners();
  }

  void clearAlerts() {
    _alerts.clear();
    _latestAlert = null;
    notifyListeners();
  }

  void clearLatestAlert() {
    _latestAlert = null;
    notifyListeners();
  }
}
