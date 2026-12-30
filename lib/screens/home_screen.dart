import 'package:flutter/material.dart';
import 'lamp_screen.dart';
import 'masha_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text('Мои устройства', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Выберите проект для управления', style: TextStyle(fontSize: 16, color: Colors.grey.shade400)),
              const SizedBox(height: 32),
              _ProjectCard(
                title: 'Лампа без Маши',
                subtitle: 'Эффекты WLED, яркость и быстрый цвет',
                badge: 'Готово • WLED',
                icon: Icons.lightbulb_outline,
                accentColor: Colors.amber,
                isLocked: false,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LampControlScreen())),
              ),
              const SizedBox(height: 20),
              _ProjectCard(
                title: 'Помощница Маша',
                subtitle: 'ИИ-собеседник Gemini и голосовой свет',
                badge: 'Готово • Gemini AI',
                icon: Icons.mic_none_rounded,
                accentColor: Colors.lightBlueAccent,
                isLocked: false,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MashaScreen())),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final bool isLocked;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF1E222A),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accentColor.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: accentColor, size: 30),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(badge, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: accentColor)),
                  ),
                  const SizedBox(height: 8),
                  Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 28),
          ],
        ),
      ),
    );
  }
}
