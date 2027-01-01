import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:workmanager/workmanager.dart';
import 'package:jugaad_mvp/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'api_service.dart';

const String workerHeartbeatTask = 'workerHeartbeat';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == workerHeartbeatTask) {
      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }

        final workerId = inputData?['worker_id'] as String?;
        if (workerId == null || workerId.isEmpty) {
          debugPrint('[HEARTBEAT] Missing worker_id. Skipping heartbeat.');
          return Future.value(false);
        }

        double? lat;
        double? lng;
        bool isMocked = false;

        try {
          final serviceEnabled = await Geolocator.isLocationServiceEnabled();
          final permission = await Geolocator.checkPermission();
          
          if (serviceEnabled &&
              permission != LocationPermission.denied &&
              permission != LocationPermission.deniedForever) {
            if (!kIsWeb) {
              try {
                final lastKnown = await Geolocator.getLastKnownPosition();
                if (lastKnown != null) {
                  lat = lastKnown.latitude;
                  lng = lastKnown.longitude;
                  isMocked = lastKnown.isMocked;
                }
              } catch (_) {}
            }
            try {
              final position = await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.medium,
                  timeLimit: Duration(seconds: 4),
                ),
              );
              lat = position.latitude;
              lng = position.longitude;
              isMocked = position.isMocked;
            } catch (_) {
              // Current position timed out, continue with lastKnown if available
            }
          }
        } catch (e) {
          debugPrint('[HEARTBEAT] Error fetching GPS position: $e');
        }

        if (isMocked) {
          debugPrint('[HEARTBEAT] SECURITY WARNING: Fake/Mock GPS detected for worker: $workerId. Telemetry suppressed.');
          return Future.value(false);
        }

        if (lat == null || lng == null) {
          debugPrint('[HEARTBEAT] No valid GPS fix available. Skipping heartbeat to avoid false location.');
          return Future.value(true);
        }
        final token = await FirebaseAuth.instance.currentUser?.getIdToken();
        if (token == null) {
          debugPrint('[HEARTBEAT] No Firebase token available. Skipping heartbeat.');
          return Future.value(false);
        }
        
        debugPrint('[HEARTBEAT] Sending heartbeat: lat=$lat, lng=$lng for worker: $workerId');
        
        final response = await http.post(
          Uri.parse('${ApiService.baseUrl}/v1/workers/$workerId/heartbeat'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'lat': lat,
            'lng': lng,
            'timestamp': DateTime.now().toUtc().toIso8601String(),
          }),
        ).timeout(const Duration(seconds: 15));
        final statusCode = response.statusCode;
        
        debugPrint('[HEARTBEAT] Heartbeat sent. Response: $statusCode');
        
        return Future.value(statusCode >= 200 && statusCode < 300);
      } catch (e) {
        debugPrint('[HEARTBEAT] Error sending heartbeat: $e');
        return Future.value(false);
      }
    }
    return Future.value(true);
  });
}

class HeartbeatService {
  static final HeartbeatService _instance = HeartbeatService._internal();
  factory HeartbeatService() => _instance;
  HeartbeatService._internal();

  bool _isInitialized = false;

  Future<void> init() async {
    if (kIsWeb) return;
    if (_isInitialized) return;
    await Workmanager().initialize(
      callbackDispatcher,
    );
    _isInitialized = true;
  }

  void startHeartbeat(String workerId) {
    if (kIsWeb) return;
    debugPrint('[HEARTBEAT] Registering periodic heartbeat task for worker: $workerId');
    Workmanager().registerPeriodicTask(
      "worker_heartbeat_task_id",
      workerHeartbeatTask,
      frequency: const Duration(minutes: 15),
      inputData: {'worker_id': workerId},
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  void stopHeartbeat() {
    if (kIsWeb) return;
    debugPrint('[HEARTBEAT] Cancelling heartbeat task');
    Workmanager().cancelByUniqueName("worker_heartbeat_task_id");
  }
}
