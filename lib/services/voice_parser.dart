import 'wled_service.dart';

class VoiceCommandResult {
  final Map<String, dynamic>? payload;
  final String feedback;
  VoiceCommandResult({this.payload, required this.feedback});
}

class VoiceParser {
  static VoiceCommandResult parse(String spokenText, List<WledPreset> presets) {
    final text = spokenText.toLowerCase().trim();

    if (text.contains('выключи') || text.contains('погаси')) {
      return VoiceCommandResult(payload: {'on': false}, feedback: 'Выключаю лампу');
    }
    if (text.contains('включи') || text.contains('зажги')) {
      return VoiceCommandResult(payload: {'on': true}, feedback: 'Включаю лампу');
    }
    if (text.contains('максимум') || text.contains('на полную')) {
      return VoiceCommandResult(payload: {'on': true, 'bri': 255}, feedback: 'Максимальная яркость');
    }
    if (text.contains('минимум') || text.contains('ночник')) {
      return VoiceCommandResult(payload: {'on': true, 'bri': 25}, feedback: 'Режим ночника');
    }

    final briMatch = RegExp(r'яркость\s+(\d+)').firstMatch(text);
    if (briMatch != null) {
      final percent = (int.tryParse(briMatch.group(1)!) ?? 50).clamp(1, 100);
      final bri = ((percent / 100) * 255).round();
      return VoiceCommandResult(payload: {'on': true, 'bri': bri}, feedback: 'Яркость $percent%');
    }

    final colors = <String, List<int>>{
      'белый': List.of(<int>[255, 255, 255]),
      'красный': List.of(<int>[255, 30, 30]),
      'зелёный': List.of(<int>[30, 255, 70]),
      'зеленый': List.of(<int>[30, 255, 70]),
      'синий': List.of(<int>[30, 90, 255]),
      'жёлтый': List.of(<int>[255, 220, 0]),
      'желтый': List.of(<int>[255, 220, 0]),
      'фиолетовый': List.of(<int>[180, 40, 255]),
    };

    for (final entry in colors.entries) {
      if (text.contains(entry.key)) {
        return VoiceCommandResult(
          payload: {
            'on': true,
            'ps': -1,
            'seg': List.of(<Map<String, dynamic>>[
              {
                'fx': 0,
                'col': List.of(<List<int>>[entry.value]),
              }
            ]),
          },
          feedback: 'Включаю цвет: ${entry.key}',
        );
      }
    }

    for (final preset in presets) {
      if (text.contains(preset.name.toLowerCase())) {
        return VoiceCommandResult(
          payload: {'on': true, 'ps': preset.id},
          feedback: 'Включаю: ${preset.name}',
        );
      }
    }

    return VoiceCommandResult(feedback: 'Не понял команду: «$spokenText»');
  }
}

