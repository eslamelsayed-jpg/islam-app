import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config.dart';
import '../core/battery.dart';
import '../main.dart';
import '../data/reciters.dart';
import '../widgets/logo_mark.dart';
import 'downloads_screen.dart';
import 'listen_screen.dart';
import 'reminders_screen.dart';
import 'reciters_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _open(BuildContext c, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط')));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('الإعدادات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          SwitchListTile(title: const Text('الوضع الداكن'), value: appState.dark, onChanged: appState.setDark),
          SwitchListTile(title: const Text('تمرير الصفحات عمودياً'), subtitle: const Text('بدلاً من التقليب الأفقي'),
              value: appState.readVertical, onChanged: appState.setVertical),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('التذكيرات'),
            subtitle: const Text('تذكير الورد وأذكار اليوم'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersScreen())),
          ),
          const _BatteryTile(),
          ListTile(
            leading: const Icon(Icons.record_voice_over_outlined),
            title: const Text('القارئ'),
            subtitle: Text(appState.reciterName),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecitersScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download_outlined),
            title: const Text('التحميل الصوتي'),
            subtitle: const Text('للاستماع دون إنترنت'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => DownloadsScreen(reciter: Reciters.byId(appState.reciter, appState.reciterName)))),
          ),
          ListTile(
            leading: const Icon(Icons.headphones_outlined),
            title: const Text('للاستماع فقط'),
            subtitle: const Text('تسجيلات كاملة للاستماع والتحميل'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ListenScreen())),
          ),
          const Divider(height: 40),
          // ---------- About ----------
          const Center(child: LogoMark(size: 96)),
          const Center(child: Text(AppConfig.nameAr, style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w700, fontSize: 40))),
          const Center(child: Text(AppConfig.nameEn, style: TextStyle(letterSpacing: 4, color: Colors.grey))),
          const SizedBox(height: 4),
          const Center(child: Text(AppConfig.sloganAr, style: TextStyle(fontFamily: 'Amiri', fontSize: 16))),
          const Center(child: Text(AppConfig.sloganEn, style: TextStyle(color: Colors.grey, fontSize: 13))),
          const SizedBox(height: 24),
          const Center(child: Text('تصميم وتطوير', style: TextStyle(color: Colors.grey))),
          const Center(child: Text(AppConfig.developer, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          const SizedBox(height: 8),
          ListTile(leading: const Icon(Icons.camera_alt_outlined), title: const Text('Instagram'),
              subtitle: const Text('@eslam._elsayed'), onTap: () => _open(context, AppConfig.instagram)),
          if (AppConfig.facebook.isNotEmpty)
            ListTile(leading: const Icon(Icons.facebook), title: const Text('Facebook'), onTap: () => _open(context, AppConfig.facebook)),
          if (AppConfig.linkedin.isNotEmpty)
            ListTile(leading: const Icon(Icons.work_outline), title: const Text('LinkedIn'), onTap: () => _open(context, AppConfig.linkedin)),
          const SizedBox(height: 16),
          const Center(child: Text('النص: المصحف العثماني برواية حفص عن عاصم · ٦٠٤ صفحة\nالتفسير: التفسير الميسر',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey))),
          const SizedBox(height: 8),
          const Center(child: Text('خط علامات الآيات: مجمع الملك فهد لطباعة المصحف الشريف — KFGQPC Hafs Smart\nالخط مُضمَّن كما هو دون تعديل، ورخصته في ملف NOTICES-KFGQPC.txt',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey))),
          const SizedBox(height: 6),
          const Center(child: Text('خطوط الصفحات: مؤسسة القرآن (Quran Foundation) — quran.foundation',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey))),
        ]),
      );
}

/// «منع إيقاف التطبيق»: whether Android may kill the app to save power, and the
/// request for the exemption.
///
/// The listening service is a foreground service now, which is what keeps the
/// sound alive when the app is left. On MIUI the exemption is the other half:
/// without it the system freezes or kills a playing app after a while, which is
/// the playback that stopped by itself.
class _BatteryTile extends StatefulWidget {
  const _BatteryTile();
  @override
  State<_BatteryTile> createState() => _BatteryTileState();
}

class _BatteryTileState extends State<_BatteryTile> with WidgetsBindingObserver {
  bool? _exempt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The answer changes on a system page outside the app, so it is read again
  /// every time he comes back instead of only once when the screen opens.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    final v = await Battery.isExempt();
    if (!mounted) return;
    setState(() => _exempt = v);
  }

  Future<void> _ask() async {
    final route = await Battery.requestExempt();
    if (!mounted) return;
    // The direct dialog answers on the spot; Xiaomi's own pages do not, so the
    // state is re-read either way and the tile never claims more than it knows.
    if (route != 'request') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اختر «بدون قيود» أو «السماح» في صفحة البطارية، ثم ارجع'),
      ));
    }
    await _read();
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.battery_saver_outlined),
        title: const Text('منع إيقاف التطبيق'),
        subtitle: Text(_exempt == null
            ? 'جارٍ التحقق…'
            : _exempt!
                ? 'مفعّل: النظام لا يوقف التطبيق لتوفير الطاقة'
                : 'غير مفعّل: قد يوقف النظام الاستماع في الخلفية — اضغط للسماح'),
        trailing: const Icon(Icons.chevron_left),
        onTap: _ask,
      );
}
