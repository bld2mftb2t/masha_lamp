import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:audioplayers/audioplayers.dart';

class MashaScreen extends StatefulWidget {
  const MashaScreen({super.key});

  @override
  State<MashaScreen> createState() => _MashaScreenState();
}

class _MashaScreenState extends State<MashaScreen> {
  static const String _serverUrl = 'https://mashalamp.ru';
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final AudioPlayer _player = AudioPlayer();
  final stt.SpeechToText _speech = stt.SpeechToText();

  final List<Map<String, String>> _messages = [
    {'sender': 'Маша', 'text': 'Привет! Я на связи. Могу поболтать, ответить на вопрос или управлять вашей лампой.'}
  ];

  bool _speakReply = true;
  bool _isSending = false;
  bool _isListening = false;
  String _lampCode = 'lamp1';

  @override
  void initState() {
    super.initState();
    _loadLampCode();
  }

  Future<void> _loadLampCode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('wled_lamp_code');
    if (saved != null && saved.isNotEmpty) {
      setState(() {
        _lampCode = saved.contains('/api/') ? saved.split('/api/').last.replaceAll('/', '') : saved;
      });
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _player.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? overrideText]) async {
    final text = (overrideText ?? _textCtrl.text).trim();
    if (text.isEmpty || _isSending) return;

    if (overrideText == null) _textCtrl.clear();
    setState(() {
      _messages.add({'sender': 'Вы', 'text': text});
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final res = await http
          .post(
            Uri.parse('$_serverUrl/api/masha/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'text': text,
              'lamp_id': _lampCode,
              'speak': _speakReply,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final reply = (data['reply'] ?? '').toString();
        final audioUrl = data['audio_url'];

        if (!mounted) return;
        setState(() {
          _messages.add({'sender': 'Маша', 'text': reply});
        });
        _scrollToBottom();

        if (_speakReply && audioUrl != null && audioUrl.toString().isNotEmpty) {
          await _player.stop();
          await _player.play(UrlSource('$_serverUrl$audioUrl'));
        }
      } else {
        throw Exception('Server error');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add({'sender': 'Маша', 'text': 'Не удалось связаться с сервером.'});
      });
      _scrollToBottom();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final ok = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _isListening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );

    if (!ok) return;
    setState(() => _isListening = true);

    await _speech.listen(
      localeId: 'ru_RU',
      listenFor: const Duration(seconds: 8),
      onResult: (r) {
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          _sendMessage(r.recognizedWords.trim());
        }
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Помощница Маша'),
        actions: [
          Row(
            children: [
              const Text('Голос', style: TextStyle(fontSize: 13, color: Colors.white70)),
              Switch(
                value: _speakReply,
                activeColor: Colors.amber,
                onChanged: (v) {
                  setState(() => _speakReply = v);
                  if (!v) _player.stop();
                },
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                final isUser = m['sender'] == 'Вы';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.amber : const Color(0xFF1E222A),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      m['text'] ?? '',
                      style: TextStyle(
                        color: isUser ? Colors.black : Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isSending)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text('Маша думает...', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  IconButton.filled(
                    onPressed: _toggleMic,
                    style: IconButton.styleFrom(
                      backgroundColor: _isListening ? Colors.redAccent : const Color(0xFF2B303B),
                    ),
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _textCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: _isListening ? 'Слушаю...' : 'Спросите Машу...',
                        filled: true,
                        fillColor: const Color(0xFF1E222A),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _sendMessage(),
                    style: IconButton.styleFrom(backgroundColor: Colors.amber),
                    icon: const Icon(Icons.send, color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

