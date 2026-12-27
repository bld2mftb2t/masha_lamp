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
  static const String cloudDomain = 'https://mashalamp.ru';
  String lampCode;
  Timer? _throttleTimer;
  Map<String, dynamic>? _pendingPayload;

  WledService({required this.lampCode});

  String get _baseUrl {
    final clean = lampCode.trim().replaceAll(RegExp(r'/$'), '');
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    // Если введён локальный IP или .local — работаем напрямую по локальной сети
    if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(clean) || clean.endsWith('.local')) {
      return 'http://$clean';
    }
    // Иначе считаем это коротким кодом лампы (lamp1, lamp2...) на нашем сервере
    return '$cloudDomain/api/$clean';
  }

  Uri get _stateUri => Uri.parse('$_baseUrl/json/state');
  Uri get _presetsUri => Uri.parse('$_baseUrl/presets.json');

  Future<bool> checkConnection() async {
    try {
      final res = await http
          .get(Uri.parse('$_baseUrl/json/info'))
          .timeout(const Duration(seconds: 3));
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
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> setSolidColor(int r, int g, int b) async {
    await sendImmediate({
      'on': true,
      'ps': -1,
      'seg': List.of(<Map<String, dynamic>>[
        {
          'fx': 0,
          'col': List.of(<List<int>>[
            List.of(<int>[r, g, b])
          ]),
        }
      ]),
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

