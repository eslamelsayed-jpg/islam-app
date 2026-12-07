import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config.dart';
import '../core/notifications.dart';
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
          const _NotifTestTile(),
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

/// "تجربة إشعار": fires one notification immediately and schedules one 10
/// seconds out through the same zonedSchedule path the reminders use, then
/// prints what the system said about each, plus the plugin's own state.
class _NotifTestTile extends StatefulWidget {
  const _NotifTestTile();
  @override
  State<_NotifTestTile> createState() => _NotifTestTileState();
}

class _NotifTestTileState extends State<_NotifTestTile> {
  bool _running = false;
  List<String> _lines = const [];

  Future<void> _run() async {
    setState(() {
      _running = true;
      _lines = const [];
    });
    final lines = <String>[];
    try {
      // The ask, and then the system's own answer: the first only says what the
      // dialog did, the second is whether notifications are actually allowed.
      final perm = await Notifications.ensureNotificationPermission();
      final allowed = await Notifications.notificationsAllowed();
      final now = await Notifications.showNow(title: 'تجربة إشعار', body: 'إشعار فوري من التطبيق');
      final later = await Notifications.scheduleInSeconds(10, title: 'تجربة إشعار', body: 'إشعار بعد ١٠ ثوانٍ');
      final diag = await Notifications.diagnostics();
      // The literal result of posting the status card, and what Android says
      // about its channel. This is the evidence a screenshot carries: it says
      // whether the post itself succeeded and whether the channel on this device
      // is the one the app created.
      final card = await Notifications.showListenStatus(text: 'تجربة من الإعدادات');
      final cardLine = card
          ? 'البطاقة: اتعملت (تُزال بعد ١٠ ثوانٍ)'
          : 'البطاقة: فشلت — ${Notifications.lastStatusError ?? 'بلا سبب'}';
      if (card) {
        Future.delayed(const Duration(seconds: 10), Notifications.cancelListenStatus);
      }
      final chanLine = 'قناة البطاقة: ${await Notifications.statusChannelReport()}';
      String verLine;
      try {
        final info = await PackageInfo.fromPlatform();
        verLine = 'الإصدار: ${info.version} (${info.buildNumber})';
      } catch (e) {
        verLine = 'الإصدار: خطأ $e';
      }
      const commit = String.fromEnvironment('COMMIT', defaultValue: '');
      final buildLine = 'البناء: ${commit.isEmpty ? 'بدون وسم (لا COMMIT في البناء)' : commit}';
      lines.addAll([
        cardLine,
        chanLine,
        verLine,
        buildLine,
        'إذن الإشعارات: ${allowed == true ? 'ممنوح' : allowed == false ? 'ممنوع' : 'غير معروف'} (الطلب: ${perm == true ? 'تم' : perm == false ? 'رُفض' : 'تعذر'})',
        'إشعار فوري: ${now ? 'تم' : 'فشل'}',
        'بعد ١٠ ثوانٍ: ${later ? 'تمت الجدولة' : 'فشل'}',
        // Whether the background audio service is up, and which channel its
        // notification goes to: without this line a missing now-playing card
        // cannot be told apart from a refused service.
        'خدمة الاستماع: ${listenAudio == null ? (listenInitError == null ? 'غير متاحة' : 'غير متاحة: $listenInitError') : 'متصلة'} · قناة التشغيل: ${Notifications.listenChannelId} · قناة البطاقة: ${Notifications.listenStatusChannelId}',
        ...diag.split('\n').where((l) => l.trim().isNotEmpty),
      ]);
    } catch (e) {
      // A failed notification query must never take the app down: it is shown
      // here instead, and the rest of the app keeps working.
      lines.add('فشل: $e');
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _lines = lines;
    });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          leading: const Icon(Icons.notification_add_outlined),
          title: const Text('تجربة إشعار'),
          subtitle: const Text('إشعار فوري، وإشعار بعد ١٠ ثوانٍ، ونتيجة كل واحد'),
          trailing: _running
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.play_arrow),
          onTap: _running ? null : _run,
        ),
        if (_lines.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(_lines.join('\n'),
                style: const TextStyle(fontSize: 12, height: 1.5)),
          ),
      ]);
}
