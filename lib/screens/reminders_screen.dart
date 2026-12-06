import 'package:flutter/material.dart';
import '../data/reminders.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  static String _hhmm(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  Future<void> _pick(BuildContext c, Reminder r) async {
    final t = await showTimePicker(
      context: c,
      initialTime: TimeOfDay(hour: r.hour, minute: r.minute),
      helpText: 'اختر وقت التذكير',
      cancelText: 'إلغاء',
      confirmText: 'تم',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) await Reminders.I.setTime(r, t.hour, t.minute);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Reminders.I,
        builder: (_, __) {
          final all = Reminders.I.all;
          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('التذكيرات',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('كل تذكير له وقته، وتقدر تقفله في أي وقت. الإشعار بيوصل حتى لو التطبيق مقفول.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(.7))),
            const SizedBox(height: 12),
            for (final r in all)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: SwitchListTile(
                  value: r.on,
                  onChanged: (v) => Reminders.I.setOn(r, v),
                  title: Text(r.title),
                  subtitle: Text(r.body, style: const TextStyle(fontSize: 12)),
                  secondary: TextButton.icon(
                    onPressed: r.on ? () => _pick(context, r) : null,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(_hhmm(r.hour, r.minute),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const Text('أذكار بعد الصلاة وفي الصلاة موجودة في التطبيق من غير إشعار.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ]);
        },
      );
}
