import 'package:flutter/material.dart';
import 'screens/lamp_screen.dart';

void main() => runApp(const SmartLampHubApp());

class SmartLampHubApp extends StatelessWidget {
  const SmartLampHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Умная Лампа & Маша',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121418),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.amber,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ModeSelectorScreen(),
    );
  }
}

class ModeSelectorScreen extends StatelessWidget {
  const ModeSelectorScreen({super.key});

  void _showLocked(BuildContext context) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Раздел «Помощница Маша» в разработке (Проект 2 на ESP32-S3)'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text('Мои устройства', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Выберите проект для управления', style: TextStyle(fontSize: 15, color: Colors.grey.shade400)),
              const SizedBox(height: 32),
              _ProjectCard(
                title: 'Лампа без Маши',
                subtitle: 'Эффекты WLED, яркость, быстрый цвет и голосовые команды',
                badge: 'Готово • WLED',
                accentColor: Colors.amber,
                icon: Icons.lightbulb_outline,
                isEnabled: true,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LampControlScreen())),
              ),
              const SizedBox(height: 20),
              _ProjectCard(
                title: 'Помощница Маша',
                subtitle: 'ИИ-собеседник, интернет-радио и умное управление светом',
                badge: 'Скоро • В разработке',
                accentColor: Colors.grey,
                icon: Icons.graphic_eq,
                isEnabled: false,
                onTap: () => _showLocked(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final String title, subtitle, badge;
  final Color accentColor;
  final IconData icon;
  final bool isEnabled;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.accentColor,
    required this.icon,
    required this.isEnabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.55,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF1E222A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isEnabled ? accentColor.withValues(alpha: 0.35) : Colors.white10,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(18)),
                child: Icon(icon, size: 30, color: accentColor),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                      child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isEnabled ? accentColor : Colors.grey.shade300)),
                    ),
                    const SizedBox(height: 8),
                    Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(isEnabled ? Icons.arrow_forward_ios : Icons.lock_outline, size: 20, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }
}

