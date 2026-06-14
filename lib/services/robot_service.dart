import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/robot_state.dart';

const String robotIp = '192.168.11.171';
const int wsPort = 8765;
const int cameraPort = 8080;

String get cameraSnapshotUrl => 'http://$robotIp:$cameraPort/snapshot';
String get cameraMjpegUrl => 'http://$robotIp:$cameraPort/stream';

class RobotService {
  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  bool _disposed = false;

  final RobotState state;

  RobotService(this.state);

  void connect() {
    if (_disposed) return;
    try {
      _channel?.sink.close();
      _channel = WebSocketChannel.connect(Uri.parse('ws://$robotIp:$wsPort'));
      _channel!.stream.listen(
        _handleMessage,
        onDone: _scheduleReconnect,
        onError: (_) => _scheduleReconnect(),
        cancelOnError: true,
      );
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!_disposed) state.setConnected(true);
      });
    } catch (e) {
      debugPrint('WebSocket connect error: $e');
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    state.setConnected(false);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), connect);
  }

  void _handleMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = data['type'] as String? ?? '';

      switch (type) {
        case 'status':
          final modeStr = data['mode'] as String? ?? 'manual';
          state.setMode(_parseMode(modeStr));
          state.setConnected(true);

        case 'sensor_data':
          state.updateSensorData(
            distance: (data['distance'] as num?)?.toDouble(),
            scanAngle: (data['scan_angle'] as num?)?.toDouble(),
            presence: data['presence'] as bool?,
            motion: data['motion'] as bool?,
            ld2420Distance: (data['ld2420_distance'] as num?)?.toDouble(),
          );

        case 'alert':
          // Capture a snapshot when alert fires in guard mode
          final photoUrl = data['photo_url'] as String? ??
              (state.mode == RobotMode.guard
                  ? '$cameraSnapshotUrl?t=${DateTime.now().millisecondsSinceEpoch}'
                  : null);

          state.addAlert(RobotAlert(
            message: data['message'] as String? ?? 'تنبيه',
            level: data['level'] == 'danger'
                ? AlertLevel.danger
                : AlertLevel.warning,
            direction: data['direction'] as String? ?? 'unknown',
            distance: (data['distance'] as num?)?.toDouble() ?? 0,
            timestamp: DateTime.now(),
            photoUrl: photoUrl,
          ));

        case 'pong':
          break;
      }
    } catch (e) {
      debugPrint('Message parse error: $e');
    }
  }

  void sendCommand(Map<String, dynamic> cmd) {
    if (_channel == null || !state.connected) return;
    try {
      _channel!.sink.add(jsonEncode(cmd));
    } catch (e) {
      debugPrint('Send error: $e');
    }
  }

  void setMode(String mode) =>
      sendCommand({'type': 'set_mode', 'mode': mode});

  void move(String direction, {int speed = 20}) =>
      sendCommand({'type': 'move', 'direction': direction, 'speed': speed});

  void stop() => sendCommand({'type': 'move', 'direction': 'stop'});

  void setScanAngle(int angle) =>
      sendCommand({'type': 'scan', 'angle': angle});

  RobotMode _parseMode(String mode) => switch (mode) {
        'scout' => RobotMode.scout,
        'guard' => RobotMode.guard,
        _ => RobotMode.manual,
      };

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _channel?.sink.close();
  }
}
