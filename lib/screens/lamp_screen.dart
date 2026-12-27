import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/wled_service.dart';
import '../services/voice_parser.dart';

class LampControlScreen extends StatefulWidget {
  const LampControlScreen({super.key});

  @override
  State<LampControlScreen> createState() => _LampControlScreenState();
}

class _LampControlScreenState extends State<LampControlScreen> {
  static const _prefIpKey = 'wled_lamp_ip';

  late WledService _wledService;
  WledState _state = const WledState();
  bool _isConnected = false;
  bool _isLoading = true;

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _lastWords = '';

  final List<Map<String, dynamic>> _quickColors = [
    {'name': 'Тёплый', 'color': const Color(0xFFFFD8A8), 'rgb': [255, 216, 168]},
    {'name': 'Красный', 'color': Colors.redAccent, 'rgb': [255, 30, 30]},
    {'name': 'Оранжевый', 'color': Colors.deepOrangeAccent, 'rgb': [255, 90, 0]},
    {'name': 'Зелёный', 'color': Colors.greenAccent, 'rgb': [30, 255, 70]},
    {'name': 'Голубой', 'color': Colors.cyanAccent, 'rgb': [0, 220, 255]},
    {'name': 'Синий', 'color': Colors.blueAccent, 'rgb': [30, 90, 255]},
    {'name': 'Фиолетовый', 'color': Colors.purpleAccent, 'rgb': [180, 40, 255]},
  ];

  @override
  void initState() {
    super.initState();
    _wledService = WledService(lampHost: '192.168.1.169');
    _initAndSync();
  }

  @override
  void dispose() {
    _wledService.dispose();
    super.dispose();
  }

  Future<void> _initAndSync() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString(_prefIpKey);
    if (savedIp != null && savedIp.isNotEmpty) {
      _wledService.lampHost = savedIp;
    }
    await _syncWithLamp();
  }

  Future<void> _syncWithLamp() async {
    setState(() => _isLoading = true);

    final online = await _wledService.checkConnection();
    if (!online) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isConnected = false;
      });
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefIpKey, _wledService.lampHost);

    final presets = await _wledService.fetchPresets();
    final newState = await _wledService.fetchState(presets);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (newState != null) {
        _state = newState;
        _isConnected = true;
      } else {
        _isConnected = false;
      }
    });
  }

  void _togglePower() {
    final nextPower = !_state.isOn;
    setState(() => _state = _state.copyWith(isOn: nextPower));
    _wledService.sendImmediate({'on': nextPower});
  }

  void _onBrightnessChanged(double value) {
    final bri = value.round();
    setState(() {
      _state = _state.copyWith(brightness: bri, isOn: true);
    });
    _wledService.sendThrottled({'on': true, 'bri': bri});
  }

  void _selectPreset(WledPreset preset) {
    setState(() {
      _state = _state.copyWith(currentPresetId: preset.id, isOn: true);
    });
    _wledService.sendImmediate({'on': true, 'ps': preset.id});
  }

  void _selectSolidColor(List<int> rgb) {
    setState(() {
      _state = _state.copyWith(currentPresetId: -1, isOn: true);
    });
    _wledService.setSolidColor(rgb[0], rgb[1], rgb[2]);
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );

    if (!available) {
      _showSnack('Распознавание речи недоступно на этом устройстве');
      return;
    }

    setState(() {
      _isListening = true;
      _lastWords = '';
    });

    await _speech.listen(
      localeId: 'ru_RU',
      listenFor: const Duration(seconds: 6),
      onResult: (result) {
        setState(() => _lastWords = result.recognizedWords);
        if (result.finalResult && _lastWords.isNotEmpty) {
          _handleVoiceCommand(_lastWords);
        }
      },
    );
  }

  void _handleVoiceCommand(String text) {
    final res = VoiceParser.parse(text, _state.presets);
    _showSnack(res.feedback);

    if (res.payload != null) {
      _wledService.sendImmediate(res.payload!);
      setState(() {
        _state = _state.copyWith(
          isOn: res.payload!['on'] ?? _state.isOn,
          brightness: res.payload!['bri'] ?? _state.brightness,
          currentPresetId: res.payload!['ps'] ?? _state.currentPresetId,
        );
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _showIpDialog() {
    final controller = TextEditingController(text: _wledService.lampHost);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Адрес лампы WLED'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '192.168.1.169 или wled.local',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              final newHost = controller.text.trim();
              if (newHost.isNotEmpty) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(_prefIpKey, newHost);
                _wledService.lampHost = newHost;
                if (ctx.mounted) Navigator.pop(ctx);
                _syncWithLamp();
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final briPercent = ((_state.brightness / 255) * 100).round();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isConnected ? Colors.greenAccent : Colors.redAccent,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Просто лампа'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _syncWithLamp,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showIpDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _syncWithLamp,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E222A),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _state.isOn ? 'Включена' : 'Выключена',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isConnected ? _wledService.lampHost : 'Нет связи с лампой',
                            style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _togglePower,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _state.isOn ? Colors.amber : const Color(0xFF2B303B),
                          ),
                          child: Icon(
                            Icons.power_settings_new,
                            size: 32,
                            color: _state.isOn ? Colors.black : Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.brightness_low, color: Colors.white70),
                      Expanded(
                        child: Slider(
                          value: _state.brightness.toDouble().clamp(1, 255),
                          min: 1,
                          max: 255,
                          activeColor: Colors.amber,
                          onChanged: _onBrightnessChanged,
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('$briPercent%', textAlign: TextAlign.end),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Быстрый цвет', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickColors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = _quickColors[index];
                  return GestureDetector(
                    onTap: () => _selectSolidColor(item['rgb'] as List<int>),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: item['color'] as Color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24, width: 2),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            const Text('Мои эффекты (Пресеты)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (_isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
            else if (_state.presets.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: const Color(0xFF1E222A), borderRadius: BorderRadius.circular(16)),
                child: const Text('Пресеты не найдены. Проверьте IP или сохраните их в WLED.', style: TextStyle(color: Colors.white70)),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _state.presets.length,
                itemBuilder: (context, index) {
                  final preset = _state.presets[index];
                  final isSelected = _state.isOn && _state.currentPresetId == preset.id;
                  return InkWell(
                    onTap: () => _selectPreset(preset),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.amber.withValues(alpha: 0.2) : const Color(0xFF1E222A),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isSelected ? Colors.amber : Colors.white10, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome, size: 20, color: isSelected ? Colors.amber : Colors.white54),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              preset.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? Colors.amber : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _toggleListening,
        backgroundColor: _isListening ? Colors.redAccent : Colors.amber,
        foregroundColor: _isListening ? Colors.white : Colors.black,
        icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
        label: Text(_isListening ? (_lastWords.isEmpty ? 'Слушаю...' : _lastWords) : 'Голос'),
      ),
    );
  }
}
