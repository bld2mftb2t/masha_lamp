import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class WledPreset {
  final int id;
  final String name;
  WledPreset({required this.id, required this.name});
}

class WledState {
  final bool isOn;
  final int brightness;
  final int currentPresetId;
  final List<WledPreset> presets;

  const WledState({
    this.isOn = false,
    this.brightness = 128,
    this.currentPresetId = -1,
    this.presets = const [],
  });

  WledState copyWith({
    bool? isOn,
    int? brightness,
    int? currentPresetId,
    List<WledPreset>? presets,
  }) {
    return WledState(
      isOn: isOn ?? this.isOn,
      brightness: brightness ?? this.brightness,
      currentPresetId: currentPresetId ?? this.currentPresetId,
      presets: presets ?? this.presets,
    );
  }
}

class WledService {
  String lampHost;
  Timer? _throttleTimer;
  Map<String, dynamic>? _pendingPayload;

  WledService({required this.lampHost});

  Uri get _stateUri => Uri.parse('http://$lampHost/json/state');
  Uri get _presetsUri => Uri.parse('http://$lampHost/presets.json');

  Future<bool> checkConnection() async {
    if (await _ping(lampHost)) return true;
    if (lampHost != 'wled.local' && await _ping('wled.local')) {
      lampHost = 'wled.local';
      return true;
    }
    return false;
  }

  Future<bool> _ping(String host) async {
    try {
      final res = await http
          .get(Uri.parse('http://$host/json/info'))
          .timeout(const Duration(seconds: 2));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<WledState?> fetchState(List<WledPreset> existingPresets) async {
    try {
      final response = await http.get(_stateUri).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return WledState(
          isOn: data['on'] ?? false,
          brightness: data['bri'] ?? 128,
          currentPresetId: data['ps'] ?? -1,
          presets: existingPresets,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<List<WledPreset>> fetchPresets() async {
    try {
      final response = await http.get(_presetsUri).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        final List<WledPreset> list = [];
        data.forEach((key, value) {
          final id = int.tryParse(key);
          if (id != null && id > 0 && value is Map && value['n'] != null) {
            list.add(WledPreset(id: id, name: value['n'].toString()));
          }
        });
        list.sort((a, b) => a.id.compareTo(b.id));
        return list;
      }
    } catch (_) {}
    return [];
  }

  Future<void> sendImmediate(Map<String, dynamic> payload) async {
    try {
      await http
          .post(
            _stateUri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  Future<void> setSolidColor(int r, int g, int b) async {
    await sendImmediate({
      'on': true,
      'ps': -1,
      'seg': [
        {
          'fx': 0,
          'col': [
            [r, g, b]
          ]
        }
      ]
    });
  }

  void sendThrottled(Map<String, dynamic> payload) {
    _pendingPayload = payload;
    if (_throttleTimer?.isActive ?? false) return;

    _flushPending();
    _throttleTimer = Timer.periodic(const Duration(milliseconds: 80), (timer) {
      if (_pendingPayload != null) {
        _flushPending();
      } else {
        timer.cancel();
      }
    });
  }

  void _flushPending() {
    if (_pendingPayload != null) {
      sendImmediate(_pendingPayload!);
      _pendingPayload = null;
    }
  }

  void dispose() {
    _throttleTimer?.cancel();
  }
}
