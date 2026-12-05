// Trail Beacon - prototype
// One phone runs BEACON mode (the hiker). Another runs SEARCH mode (the searcher).
// The searcher's screen shows signal strength and WARMER / COLDER,
// and vibrates faster as you get closer - like an avalanche beacon.

import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Shared ID every Trail Beacon phone broadcasts and listens for.
/// Searchers ignore every other Bluetooth device.
const String kServiceUuid = 'a7c1e9b2-4f3d-4c8a-9e21-6b5d0f2a7c11';

void main() => runApp(const TrailBeaconApp());

class TrailBeaconApp extends StatelessWidget {
  const TrailBeaconApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trail Beacon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepOrange,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

/// Asks for the Bluetooth permissions each platform needs.
Future<bool> requestBluetoothPermissions() async {
  if (Platform.isAndroid) {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse, // only needed on Android 11 and older
    ].request();
    final needed = [
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
    ];
    // On Android 12+ scan/advertise are what matter.
    return needed.every((p) =>
        statuses[p] == PermissionStatus.granted ||
        statuses[p] == PermissionStatus.limited);
  } else {
    final status = await Permission.bluetooth.request();
    return status.isGranted || status.isLimited;
  }
}

// ───────────────────────────── HOME ─────────────────────────────

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _open(BuildContext context, Widget screen) async {
    final ok = await requestBluetoothPermissions();
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bluetooth permission is needed. Allow it in Settings.'),
      ));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trail Beacon')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BigButton(
              icon: Icons.hiking,
              label: "I'm hiking\n(turn on beacon)",
              color: Colors.green.shade700,
              onTap: () => _open(context, const BeaconScreen()),
            ),
            const SizedBox(height: 24),
            _BigButton(
              icon: Icons.radar,
              label: 'Search for a hiker',
              color: Colors.deepOrange.shade700,
              onTap: () => _open(context, const SearchScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 48),
        label: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// ──────────────────────────── BEACON ────────────────────────────

class BeaconScreen extends StatefulWidget {
  const BeaconScreen({super.key});

  @override
  State<BeaconScreen> createState() => _BeaconScreenState();
}

class _BeaconScreenState extends State<BeaconScreen> {
  final FlutterBlePeripheral _peripheral = FlutterBlePeripheral();
  String _status = 'Starting beacon...';
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final supported = await _peripheral.isSupported;
      if (!supported) {
        setState(() => _status = 'This phone cannot broadcast Bluetooth beacons.');
        return;
      }
      await _peripheral.start(
        advertiseData: AdvertiseData(serviceUuid: kServiceUuid),
        advertiseSettings: AdvertiseSettings(
          // Low power = about one broadcast per second. Lasts for days.
          advertiseMode: AdvertiseMode.advertiseModeLowPower,
          // Highest transmit power = most range (Android only; iPhone sets its own).
          txPowerLevel: AdvertiseTxPower.advertiseTxPowerHigh,
          timeout: 0, // never stop on its own
          connectable: false,
        ),
      );
      setState(() {
        _on = true;
        _status = 'Beacon is ON.\nSearchers with the app can find this phone.';
      });
    } catch (e) {
      setState(() => _status = 'Could not start beacon:\n$e');
    }
  }

  Future<void> _stop() async {
    try {
      await _peripheral.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beacon mode')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_on ? Icons.wifi_tethering : Icons.wifi_tethering_off,
                  size: 120, color: _on ? Colors.greenAccent : Colors.grey),
              const SizedBox(height: 24),
              Text(_status,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 32),
              const Text(
                'Test tip: lock the screen and put the phone in a pocket. '
                'That is the real-world case.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────── SEARCH ────────────────────────────

/// Tracks one beacon's signal, smoothed so the reading doesn't jump around.
class _Track {
  double smoothed;
  DateTime lastSeen;
  final List<_Sample> history = [];

  _Track(int rssi, this.lastSeen) : smoothed = rssi.toDouble();

  void add(int rssi, DateTime at) {
    // Exponential smoothing: 30% new reading, 70% previous.
    smoothed = smoothed * 0.7 + rssi * 0.3;
    lastSeen = at;
    history.add(_Sample(at, smoothed));
    history.removeWhere((s) => at.difference(s.at).inSeconds > 10);
  }

  /// Change in signal over the last ~3 seconds. Positive = getting closer.
  double trend(DateTime now) {
    final old = history.where((s) => now.difference(s.at).inMilliseconds >= 3000);
    if (old.isEmpty) return 0;
    return smoothed - old.last.value;
  }
}

class _Sample {
  final DateTime at;
  final double value;
  _Sample(this.at, this.value);
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final Map<String, _Track> _tracks = {};
  StreamSubscription<List<ScanResult>>? _sub;
  Timer? _ticker;
  DateTime _lastBuzz = DateTime.fromMillisecondsSinceEpoch(0);
  String? _error;

  @override
  void initState() {
    super.initState();
    _startScan();
    // Refresh screen + vibration 5 times a second.
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  Future<void> _startScan() async {
    try {
      if (await FlutterBluePlus.isSupported == false) {
        setState(() => _error = 'Bluetooth is not supported on this phone.');
        return;
      }
      // Wait until Bluetooth is switched on.
      await FlutterBluePlus.adapterState
          .where((s) => s == BluetoothAdapterState.on)
          .first
          .timeout(const Duration(seconds: 10));

      _sub = FlutterBluePlus.onScanResults.listen((results) {
        final now = DateTime.now();
        for (final r in results) {
          final id = r.device.remoteId.str;
          final t = _tracks[id];
          if (t == null) {
            _tracks[id] = _Track(r.rssi, now);
          } else if (r.timeStamp.isAfter(t.lastSeen)) {
            t.add(r.rssi, now);
          }
        }
      });

      await FlutterBluePlus.startScan(
        withServices: [Guid(kServiceUuid)], // only Trail Beacon phones
        continuousUpdates: true, // keep reporting signal strength
        androidScanMode: AndroidScanMode.lowLatency, // fastest scanning
      );
    } on TimeoutException {
      setState(() => _error = 'Turn Bluetooth on, then reopen this screen.');
    } catch (e) {
      setState(() => _error = 'Could not start search:\n$e');
    }
  }

  _Track? _strongest(DateTime now) {
    _Track? best;
    for (final t in _tracks.values) {
      if (now.difference(t.lastSeen).inSeconds > 5) continue; // lost
      if (best == null || t.smoothed > best.smoothed) best = t;
    }
    return best;
  }

  void _tick() {
    if (!mounted) return;
    final now = DateTime.now();
    final best = _strongest(now);
    if (best != null) {
      // Vibrate faster as signal gets stronger: -100 dBm => every 2s, -40 => every 0.2s
      final strength = ((best.smoothed + 100) / 60).clamp(0.0, 1.0);
      final intervalMs = (2000 - strength * 1800).round();
      if (now.difference(_lastBuzz).inMilliseconds >= intervalMs) {
        HapticFeedback.heavyImpact();
        _lastBuzz = now;
      }
    }
    setState(() {});
  }

  /// Very rough distance guess. Trees, bodies and terrain change this a lot.
  double _roughMetres(double rssi) {
    const rssiAt1m = -59.0;
    const pathLoss = 2.5; // outdoors with some obstruction
    return math.pow(10, (rssiAt1m - rssi) / (10 * pathLoss)).toDouble();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _sub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final best = _strongest(now);

    Widget body;
    if (_error != null) {
      body = Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20));
    } else if (best == null) {
      body = const Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.radar, size: 120, color: Colors.white38),
        SizedBox(height: 24),
        Text('Searching...\nNo beacon in range',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 26)),
        SizedBox(height: 12),
        Text('Walk slowly. Sweep the phone side to side.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
      ]);
    } else {
      final trend = best.trend(now);
      final String word;
      final Color colour;
      final IconData arrow;
      if (trend > 2) {
        word = 'WARMER';
        colour = Colors.redAccent;
        arrow = Icons.arrow_upward;
      } else if (trend < -2) {
        word = 'COLDER';
        colour = Colors.lightBlueAccent;
        arrow = Icons.arrow_downward;
      } else {
        word = 'STEADY';
        colour = Colors.amberAccent;
        arrow = Icons.remove;
      }
      final strength = ((best.smoothed + 100) / 60).clamp(0.0, 1.0);
      final metres = _roughMetres(best.smoothed);

      body = Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(arrow, size: 110, color: colour),
        Text(word,
            style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: colour)),
        const SizedBox(height: 28),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: strength,
            minHeight: 28,
            color: colour,
            backgroundColor: Colors.white12,
          ),
        ),
        const SizedBox(height: 16),
        Text('Signal: ${best.smoothed.toStringAsFixed(0)} dBm',
            style: const TextStyle(fontSize: 22)),
        Text('Roughly ${metres < 1 ? '<1' : metres.toStringAsFixed(0)} m away (very rough)',
            style: const TextStyle(fontSize: 16, color: Colors.white70)),
        const SizedBox(height: 16),
        Text('Beacons heard: ${_tracks.values.where((t) => now.difference(t.lastSeen).inSeconds <= 5).length}',
            style: const TextStyle(color: Colors.white54)),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Search mode')),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: body)),
    );
  }
}
