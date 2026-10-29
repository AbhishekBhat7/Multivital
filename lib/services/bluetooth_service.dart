import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/uuids.dart';
import '../constants/strings.dart';
import '../database/database_helper.dart';
import '../models/session_model.dart';
import '../utils/helpers.dart';

class LivePoint {
  final DateTime time;
  final double value;
  LivePoint(this.time, this.value);
}

class BleService extends ChangeNotifier {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _charLive;
  BluetoothCharacteristic? _charVital;
  BluetoothCharacteristic? _charExtra;

  bool isScanning = false;
  bool isConnected = false;
  String status = AppStrings.disconnected;

  final List<LivePoint> liveData = [];

  List<String> vitals = List.filled(6, AppStrings.defaultValue);
  List<String> extras = List.filled(5, AppStrings.defaultValue);

  // Play / Pause state
  bool isPaused = false;

  // Recording state
  bool isRecording = false;
  int recordingSeconds = 0;
  int _finalDurationSeconds = 0;
  DateTime? recordingStartTime;
  DateTime? _recordingEndTime;
  final List<LivePoint> _recordedGraphData = [];
  final List<SessionVitalSnapshot> _recordedVitals = [];
  Timer? _recordingTimer;

  // Demo Simulation
  bool isSimulating = false;
  Timer? _simTimer;
  double _simAngle = 0;

  DateTime _lastLiveNotify = DateTime.fromMillisecondsSinceEpoch(0);
  bool _pendingLiveNotify = false;

  void _throttledNotify() {
    final now = DateTime.now();
    if (now.difference(_lastLiveNotify).inMilliseconds >= 33) {
      _lastLiveNotify = now;
      notifyListeners();
    } else if (!_pendingLiveNotify) {
      _pendingLiveNotify = true;
      Timer(const Duration(milliseconds: 33), () {
        _pendingLiveNotify = false;
        _lastLiveNotify = DateTime.now();
        notifyListeners();
      });
    }
  }

  StreamSubscription<List<int>>? _subLive;
  StreamSubscription<List<int>>? _subVital;
  StreamSubscription<List<int>>? _subExtra;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<ScanResult>>? _scanSub;

  Timer? _pollTimer;

  Future<void> requestPermissions() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
  }

  void togglePause() {
    isPaused = !isPaused;
    notifyListeners();
  }

  void startRecording() {
    if (isRecording) return;
    isRecording = true;
    recordingSeconds = 0;
    _finalDurationSeconds = 0;
    recordingStartTime = DateTime.now();
    _recordingEndTime = null;
    _recordedGraphData.clear();
    _recordedVitals.clear();

    // Only record data from this moment forward (do not prepend older liveData)

    // Initial snapshot of current vitals and extras
    _recordCurrentVitalsSnapshot();

    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      recordingSeconds++;
      // Take snapshot every 5 seconds so there is a regular timeline
      if (recordingSeconds % 5 == 0) {
        _recordCurrentVitalsSnapshot();
      }
      notifyListeners();
    });

    notifyListeners();
  }

  void _recordCurrentVitalsSnapshot() {
    _recordedVitals.add(SessionVitalSnapshot(
      timestamp: DateTime.now(),
      vitals: List<String>.from(vitals),
      extras: List<String>.from(extras),
    ));
  }

  /// Freezes recording immediately when user clicks Stop, so the dialog time is not counted
  void pauseRecordingForSave() {
    if (!isRecording) return;
    _recordingTimer?.cancel();
    _recordingTimer = null;
    isRecording = false;
    _recordingEndTime = DateTime.now();
    _finalDurationSeconds = recordingSeconds;
    _recordCurrentVitalsSnapshot();
    notifyListeners();
  }

  void discardRecording() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    isRecording = false;
    _recordedGraphData.clear();
    _recordedVitals.clear();
    recordingSeconds = 0;
    _finalDurationSeconds = 0;
    recordingStartTime = null;
    _recordingEndTime = null;
    notifyListeners();
  }

  Future<RecordedSession?> saveRecording({String? customTitle}) async {
    final endTime = _recordingEndTime ?? DateTime.now();
    final duration = _finalDurationSeconds > 0
        ? _finalDurationSeconds
        : (recordingSeconds > 0 ? recordingSeconds : 1);
    final startTime = recordingStartTime ??
        endTime.subtract(Duration(seconds: duration));

    final title = customTitle ??
        'Session ${Helpers.formatDate(startTime)} ${Helpers.formatTime(startTime)}';

    final session = RecordedSession(
      title: title,
      startTime: startTime,
      endTime: endTime,
      durationSeconds: duration,
      graphData: List<LivePoint>.from(_recordedGraphData),
      vitalsHistory: List<SessionVitalSnapshot>.from(_recordedVitals),
    );

    try {
      final id = await DatabaseHelper.instance.insertSession(session);
      final saved = session.copyWith(id: id);
      discardRecording();
      return saved;
    } catch (e) {
      debugPrint("Error saving session: $e");
      discardRecording();
      return session;
    }
  }

  Future<RecordedSession?> stopRecording({String? customTitle}) async {
    if (isRecording) {
      pauseRecordingForSave();
    }
    return await saveRecording(customTitle: customTitle);
  }

  void toggleSimulation() {
    if (isSimulating) {
      stopSimulation();
    } else {
      startSimulation();
    }
  }

  void startSimulation() {
    if (isSimulating) return;
    isSimulating = true;
    isConnected = true;
    status = "Demo Device (Simulated)";
    vitals = ["72", "98", "16", "36.8", "55", "120/80"];
    extras = ["150", "90", "20", "380", "410"];
    notifyListeners();

    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      _simAngle += 0.2;
      final cycle = _simAngle % (2 * 3.14159);
      double val = 25.0;
      if (cycle >= 1.5 && cycle <= 1.8) {
        val = 110.0 * (1.0 - (cycle - 1.65).abs() * 6);
      } else if (cycle >= 2.2 && cycle <= 2.8) {
        val = 40.0;
      }
      val += (t.tick % 4 == 0 ? 3.0 : -2.0);

      final point = LivePoint(DateTime.now(), val);

      if (isRecording) {
        _recordedGraphData.add(point);
      }

      if (!isPaused) {
        liveData.add(point);
        if (liveData.length > 60) liveData.removeAt(0);
        _throttledNotify();
      }
    });
  }

  void stopSimulation() {
    _simTimer?.cancel();
    _simTimer = null;
    isSimulating = false;
    if (_device == null) {
      isConnected = false;
      status = AppStrings.disconnected;
    }
    notifyListeners();
  }

  Future<void> startScan() async {
    isScanning = true;
    status = AppStrings.scanning;
    notifyListeners();

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 8));

    _scanSub = FlutterBluePlus.scanResults.listen((results) async {
      for (ScanResult r in results) {
        for (String name in AppStrings.deviceNames) {
          if (r.device.platformName.contains(name)) {
            await FlutterBluePlus.stopScan();
            _scanSub?.cancel();
            _scanSub = null;
            _connectToDevice(r.device);
            return;
          }
        }
      }
    });

    Future.delayed(const Duration(seconds: 9), () {
      if (!isConnected) {
        isScanning = false;
        status = AppStrings.deviceNotFound;
        _scanSub?.cancel();
        _scanSub = null;
        notifyListeners();
      }
    });
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    status = AppStrings.connecting;
    notifyListeners();

    try {
      await device.connect(timeout: const Duration(seconds: 10));
      _device = device;

      _connSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _cleanup();
        }
      });

      isConnected = true;
      isScanning = false;
      status = AppStrings.connected(device.platformName);
      notifyListeners();

      await _discoverServices();
    } catch (e) {
      isScanning = false;
      status = AppStrings.disconnected;
      notifyListeners();
    }
  }

  Future<void> _discoverServices() async {
    if (_device == null) return;
    List<BluetoothService> services = await _device!.discoverServices();

    for (var service in services) {
      if (service.uuid.toString().toLowerCase() == AppUuids.service) {
        for (var c in service.characteristics) {
          final uuid = c.uuid.toString().toLowerCase();

          if (uuid == AppUuids.charLive) {
            _charLive = c;
            await c.setNotifyValue(true);
            _subLive = c.lastValueStream.listen(_handleLive);
            try {
              final v = await c.read();
              _handleLive(v);
            } catch (_) {}
          } else if (uuid == AppUuids.charVital) {
            _charVital = c;
            await c.setNotifyValue(true);
            _subVital = c.lastValueStream.listen(_handleVitals);
            try {
              final v = await c.read();
              _handleVitals(v);
            } catch (_) {}
          } else if (uuid == AppUuids.charExtra) {
            _charExtra = c;
            await c.setNotifyValue(true);
            _subExtra = c.lastValueStream.listen(_handleExtras);
            try {
              final v = await c.read();
              _handleExtras(v);
            } catch (_) {}
          }
        }
      }
    }

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        if (_charVital != null) {
          final v = await _charVital!.read();
          _handleVitals(v);
        }
        if (_charExtra != null) {
          final v = await _charExtra!.read();
          _handleExtras(v);
        }
      } catch (e) {
        debugPrint("Poll error: $e");
      }
    });
  }

  void _handleLive(List<int> value) {
    if (value.isEmpty) return;
    final str = Helpers.decodeBleValue(value);
    final num = double.tryParse(str);
    if (num == null) return;
    final point = LivePoint(DateTime.now(), num);

    if (isRecording) {
      _recordedGraphData.add(point);
    }

    if (!isPaused) {
      liveData.add(point);
      if (liveData.length > 60) liveData.removeAt(0);
      _throttledNotify();
    }
  }

  void _handleVitals(List<int> value) {
    if (value.isEmpty) return;
    final str = Helpers.decodeBleValue(value);
    final parts = str.split(',');
    if (parts.isEmpty) return;
    for (int i = 0; i < 6 && i < parts.length; i++) {
      final v = parts[i].trim();
      if (v.isNotEmpty) vitals[i] = v;
    }
    if (isRecording) {
      _recordCurrentVitalsSnapshot();
    }
    notifyListeners();
  }

  void _handleExtras(List<int> value) {
    if (value.isEmpty) return;
    final str = Helpers.decodeBleValue(value);
    final parts = str.split(',');
    if (parts.isEmpty) return;
    for (int i = 0; i < 5 && i < parts.length; i++) {
      final v = parts[i].trim();
      if (v.isNotEmpty) extras[i] = v;
    }
    if (isRecording) {
      _recordCurrentVitalsSnapshot();
    }
    notifyListeners();
  }

  void _cleanup() {
    _subLive?.cancel();
    _subVital?.cancel();
    _subExtra?.cancel();
    _connSub?.cancel();
    _pollTimer?.cancel();
    _subLive = null;
    _subVital = null;
    _subExtra = null;
    _connSub = null;
    _pollTimer = null;
    isConnected = false;
    status = AppStrings.disconnected;
    notifyListeners();
  }

  Future<void> disconnect() async {
    stopSimulation();
    _cleanup();
    await _device?.disconnect();
    liveData.clear();
    vitals = List.filled(6, AppStrings.defaultValue);
    extras = List.filled(5, AppStrings.defaultValue);
    notifyListeners();
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _simTimer?.cancel();
    _cleanup();
    _device?.disconnect();
    super.dispose();
  }
}
