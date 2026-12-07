// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Investor UI demo: no VPN tunnel, connection, or live telemetry.
Future<void> runIOS() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const AkadInvestorDemo());
}

const bool privateVPNBuild = bool.fromEnvironment('AKAD_PRIVATE_VPN', defaultValue: false);
const bg = Color(0xFF07152C);
const panel = Color(0xFF102749);
const cyan = Color(0xFF4DDEEF);
const muted = Color(0xFF9BAFCC);
const green = Color(0xFF7EEDC5);

class DemoNode {
  const DemoNode(this.fa, this.en, this.flag, this.country, this.ping, this.tier);
  final String fa, en, flag, country, tier;
  final int ping;
}

const nodes = <DemoNode>[
  DemoNode('فرانکفورت', 'Frankfurt', '🇩🇪', 'DE', 31, 'Plus'),
  DemoNode('آمستردام', 'Amsterdam', '🇳🇱', 'NL', 43, 'Plus'),
  DemoNode('استانبول', 'Istanbul', '🇹🇷', 'TR', 56, 'Basic'),
  DemoNode('پاریس', 'Paris', '🇫🇷', 'FR', 52, 'Plus'),
  DemoNode('لندن', 'London', '🇬🇧', 'GB', 65, 'Basic'),
  DemoNode('تورنتو', 'Toronto', '🇨🇦', 'CA', 114, 'Plus'),
  DemoNode('نیویورک', 'New York', '🇺🇸', 'US', 127, 'Plus'),
  DemoNode('سنگاپور', 'Singapore', '🇸🇬', 'SG', 177, 'Plus'),
];

class AkadInvestorDemo extends StatefulWidget {
  const AkadInvestorDemo({super.key});
  @override
  State<AkadInvestorDemo> createState() => _DemoState();
}

class _DemoState extends State<AkadInvestorDemo> {
  static const _vpn = MethodChannel('akad_vpn/ios');
  String vpnStatus = 'disconnected';
  bool vpnConfigured = false;
  String? vpnError;

  Future<void> vpnAction(String method) async {
    try {
      final result = await _vpn.invokeMapMethod<String, dynamic>(method);
      if (!mounted) return;
      if (method == 'status') {
        setState(() {
          vpnStatus = result?['status'] as String? ?? 'unknown';
          vpnConfigured = result?['configured'] == true;
          vpnError = null;
        });
      } else {
        await vpnAction('status');
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => vpnError = error.message ?? error.code);
    } catch (error) {
      if (!mounted) return;
      setState(() => vpnError = error.toString());
    }
  }

  int tab = 0, selected = 0;
  bool persian = true, favoritesOnly = false, autoConnect = false;
  bool killSwitch = true, notifications = true;
  String search = '', filter = 'All';
  final favorites = <int>{0, 1, 2};
  String t(String fa, String en) => persian ? fa : en;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AkadVPN Investor Demo',
    theme: ThemeData(
      useMaterial3: true, brightness: Brightness.dark,
      fontFamily: persian ? 'Vazirmatn' : 'Inter',
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: cyan, surface: panel)),
    home: Directionality(
      textDirection: persian ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(child: Column(children: [
          _header(),
          Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(tab),
              child: switch (tab) {
                0 => _home(),
                1 => _locations(),
                2 => _insights(),
                _ => _settings(),
              }))),
          _navigation(),
        ])),
      )),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(21, 14, 21, 12),
    child: Row(children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [cyan, Color(0xFF328CCF)]),
          borderRadius: BorderRadius.circular(13)),
        child: const Icon(Icons.shield_rounded, color: bg, size: 26)),
      const SizedBox(width: 11),
      const Text('AkadVPN', textDirection: TextDirection.ltr,
        style: TextStyle(fontFamily: 'Inter',
          fontWeight: FontWeight.w800, fontSize: 21)),
      const Spacer(),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: cyan.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: cyan.withValues(alpha: .35))),
        child: const Text('INVESTOR DEMO', textDirection: TextDirection.ltr,
          style: TextStyle(fontFamily: 'Inter', color: cyan,
            fontWeight: FontWeight.w800, letterSpacing: .5, fontSize: 9))),
    ]));

  void preview() {
    showModalBottomSheet<void>(context: context,
      backgroundColor: panel, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius:
        BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(25, 28, 25, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.verified_user_outlined, color: cyan, size: 64),
          const SizedBox(height: 17),
          Text(t('پیش‌نمایش تجربه اتصال', 'Connection experience preview'),
            textAlign: TextAlign.center, style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(t('این یک نمایش محصول برای سرمایه‌گذار است. '
              'اتصال VPN، تست سرعت و انتقال ترافیک انجام نمی‌شود.',
              'This is an investor presentation. No VPN connection, '
              'speed test, or packet routing takes place.'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.65)),
          const SizedBox(height: 18),
          _line(Icons.location_on_outlined,
            t('موقعیت انتخابی', 'Selected location'),
            persian ? nodes[selected].fa : nodes[selected].en),
          _line(Icons.hub_outlined, t('پروتکل‌های هدف', 'Planned protocols'),
            'VLESS · Trojan · WireGuard'),
          _line(Icons.shield_outlined, t('وضعیت', 'Status'),
            t('فقط نمایش رابط کاربری', 'UI only')),
          const SizedBox(height: 18),
          _primary(t('متوجه شدم', 'Got it'), Icons.check_rounded,
            () => Navigator.pop(context)),
        ]),
      ));
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(21, 12, 21, 26),
    children: [
      Text(t('امنیت، با یک لمس', 'Privacy in one tap'),
        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(t('یک تجربه ساده و زیبا برای حریم خصوصی',
          'A simple, elegant privacy experience'),
        style: const TextStyle(color: muted, fontSize: 12)),
      const SizedBox(height: 21),
      Container(padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF17365D), panel, bg],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: cyan.withValues(alpha: .14))),
        child: Column(children: [
          const SizedBox(height: 13),
          SizedBox(width: 172, height: 172,
            child: Stack(alignment: Alignment.center, children: [
              Container(width: 170, height: 170, decoration: BoxDecoration(
                shape: BoxShape.circle, border: Border.all(
                  color: cyan.withValues(alpha: .15)))),
              Container(width: 140, height: 140, decoration: BoxDecoration(
                shape: BoxShape.circle, border: Border.all(
                  color: cyan.withValues(alpha: .38)))),
              Container(width: 113, height: 113, decoration:
                const BoxDecoration(shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [
                    Color(0xFF31618B), Color(0xFF142F54)]))),
              const Icon(Icons.power_settings_new_rounded,
                size: 62, color: cyan),
            ])),
          const SizedBox(height: 18),
          Text(t('آماده برای پیش‌نمایش', 'Ready for preview'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(t('اتصال VPN در این دمو غیرفعال است',
              'VPN is disabled in this demo'),
            style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 21),
          _primary(t('مشاهده تجربه اتصال', 'Explore connection flow'),
            Icons.play_arrow_rounded, preview),
        ])),
      const SizedBox(height: 20),
      _section(t('موقعیت انتخابی', 'Selected location'),
        t('تغییر', 'Change'), () => setState(() => tab = 1)),
      const SizedBox(height: 10),
      _node(selected, compact: true),
      const SizedBox(height: 15),
      Row(children: [
        Expanded(child: _metric(Icons.security_rounded,
          t('حفاظت', 'Protection'), t('در حال توسعه', 'In development'))),
        const SizedBox(width: 10),
        Expanded(child: _metric(Icons.hub_outlined,
          t('پروتکل', 'Protocol'), t('قابل تنظیم', 'Configurable'))),
      ]),
      const SizedBox(height: 17),
      _note(t('این نسخه برای نمایش محصول است؛ سرورها و اعداد زنده نیستند.',
        'Investor preview: locations and metrics are illustrative, not live.')),
    ]);

  Widget _locations() {
    final results = List.generate(nodes.length, (i) => i).where((i) {
      final n = nodes[i], q = search.trim().toLowerCase();
      return (!favoritesOnly || favorites.contains(i)) &&
        (filter == 'All' || n.tier == filter) &&
        (q.isEmpty || n.fa.contains(q) || n.en.toLowerCase().contains(q) ||
          n.country.toLowerCase().contains(q));
    }).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(21, 12, 21, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t('انتخاب سرور', 'Choose a location'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(t('سرورهای نمونه برای معرفی امکانات',
              'Illustrative server list for the product demo'),
            style: const TextStyle(color: muted, fontSize: 11)),
          const SizedBox(height: 16),
          TextField(onChanged: (v) => setState(() => search = v),
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded, color: muted),
              hintText: t('جستجوی شهر یا کشور...', 'Search cities or countries...'),
              hintStyle: const TextStyle(color: muted, fontSize: 12),
              filled: true, fillColor: panel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none))),
          const SizedBox(height: 11),
          Row(children: [
            for (final tag in ['All', 'Basic', 'Plus']) ...[
              _chip(tag), const SizedBox(width: 7)],
            const Spacer(),
            IconButton(onPressed: () => setState(() =>
              favoritesOnly = !favoritesOnly),
              icon: Icon(favoritesOnly ? Icons.star_rounded :
                Icons.star_border_rounded,
                color: favoritesOnly ? cyan : muted)),
          ]),
        ])),
      Expanded(child: results.isEmpty ?
        Center(child: Text(t('موردی پیدا نشد', 'No results'),
          style: const TextStyle(color: muted))) :
        ListView.separated(
          padding: const EdgeInsets.fromLTRB(21, 6, 21, 22),
          itemCount: results.length,
          separatorBuilder: (context, index) => const SizedBox(height: 9),
          itemBuilder: (_, i) => _node(results[i]))),
    ]);
  }

  Widget _node(int id, {bool compact = false}) {
    final n = nodes[id], active = selected == id;
    return Material(color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() {
          selected = id;
          if (!compact) tab = 0;
        }),
        child: AnimatedContainer(duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF17385C) : panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ?
              cyan.withValues(alpha: .5) :
              Colors.white.withValues(alpha: .06))),
          child: Row(children: [
            Container(width: 45, height: 45, alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(13)),
              child: Text(n.flag, style: const TextStyle(fontSize: 23))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(persian ? n.fa : n.en,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('${n.country}  ·  ${n.tier}  ·  ${n.ping} ms*',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontFamily: 'Inter',
                    fontSize: 10, color: muted)),
              ])),
            if (active) const Icon(Icons.check_circle_rounded, color: green),
            if (!compact) IconButton(
              onPressed: () => setState(() =>
                favorites.contains(id) ? favorites.remove(id) : favorites.add(id)),
              icon: Icon(favorites.contains(id) ?
                Icons.star_rounded : Icons.star_border_rounded,
                color: favorites.contains(id) ? cyan : muted)),
            if (compact) const Icon(Icons.chevron_right_rounded, color: muted),
          ]),
        )));
  }

  Widget _insights() => ListView(
    padding: const EdgeInsets.fromLTRB(21, 12, 21, 25), children: [
      Text(t('نمای کلی محصول', 'Product insights'),
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(t('اطلاعات نمونه برای نمایش داشبورد',
          'Illustrative dashboard data, not live telemetry'),
        style: const TextStyle(color: muted, fontSize: 12)),
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: panel,
          borderRadius: BorderRadius.circular(21)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.analytics_outlined, color: cyan),
            const SizedBox(width: 9),
            Expanded(child: Text(t('نمودار نمایشی مصرف', 'Sample traffic chart'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            const Text('DEMO', style: TextStyle(
              fontFamily: 'Inter', color: cyan, fontSize: 10)),
          ]),
          const SizedBox(height: 22),
          SizedBox(height: 138, child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final h in <double>[42,72,53,93,62,115,86,128,69,108,91,124])
                Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(height: h,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [cyan, Color(0xFF225580)]),
                      borderRadius: BorderRadius.circular(5))))),
            ])),
          const SizedBox(height: 11),
          const Text('ILLUSTRATIVE · NOT LIVE', style: TextStyle(
            fontFamily: 'Inter', fontSize: 10, color: muted)),
        ])),
      const SizedBox(height: 13),
      Row(children: [
        Expanded(child: _metric(Icons.south_rounded,
          t('دانلود نمونه', 'Sample download'), '12.8 GB')),
        const SizedBox(width: 10),
        Expanded(child: _metric(Icons.north_rounded,
          t('آپلود نمونه', 'Sample upload'), '4.3 GB')),
      ]),
      const SizedBox(height: 13),
      Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: panel,
          borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          _line(Icons.shield_outlined, t('رمزنگاری', 'Encryption'),
            t('در نقشه راه', 'Planned')),
          _line(Icons.wifi_tethering_rounded,
            t('اندازه‌گیری زنده', 'Live measurements'),
            t('غیرفعال', 'Disabled')),
          _line(Icons.smartphone_outlined,
            t('پلتفرم نمایشی', 'Demo platform'), 'iOS'),
        ])),
      const SizedBox(height: 17),
      _note(t('تمام آمار این صفحه ساختگی هستند و از سرور دریافت نشده‌اند.',
        'All statistics on this screen are fictional and not server-sourced.')),
    ]);

  Widget _settings() => ListView(
    padding: const EdgeInsets.fromLTRB(21, 12, 21, 25), children: [
      Text(t('تنظیمات', 'Settings'),
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(t('شخصی‌سازی و مرور امکانات در حال توسعه',
          'Preferences and features in development'),
        style: const TextStyle(color: muted, fontSize: 12)),
      const SizedBox(height: 19),
      _section(t('ترجیحات', 'Preferences')),
      const SizedBox(height: 10),
      _settingsCard([
        _switch(Icons.language_rounded, t('زبان فارسی', 'Persian language'),
          persian, (v) => setState(() => persian = v)),
        _switch(Icons.notifications_outlined,
          t('اعلان‌ها (نمایشی)', 'Notifications (preview)'),
          notifications, (v) => setState(() => notifications = v)),
      ]),
      const SizedBox(height: 18),
      _section(t('امکانات آینده', 'Planned features')),
      const SizedBox(height: 10),
      _settingsCard([
        _switch(Icons.bolt_rounded, t('اتصال خودکار (نمایشی)', 'Auto connect (preview)'),
          autoConnect, (v) => setState(() => autoConnect = v)),
        _switch(Icons.gpp_good_outlined, t('کلید قطع اضطراری (نمایشی)',
          'Kill switch (preview)'), killSwitch,
          (v) => setState(() => killSwitch = v)),
      ]),
      const SizedBox(height: 18),
      if (privateVPNBuild) ...[
        _section(t('تنظیم خصوصی VPN', 'Private VPN setup')),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: panel,
            borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            _line(Icons.vpn_key_outlined, t('وضعیت سیستم', 'System status'), vpnStatus),
            _line(Icons.verified_user_outlined, t('پروفایل نصب', 'Provisioned profile'),
              vpnConfigured ? t('ثبت شده', 'Configured') : t('ثبت نشده', 'Not configured')),
            const SizedBox(height: 8),
            _primary(t('ساخت پروفایل VPN', 'Configure VPN'),
              Icons.add_circle_outline, () => vpnAction('prepare')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => vpnAction('prepareExperimental'),
              icon: const Icon(Icons.science_outlined),
              label: Text(t('ثبت پروفایل آزمایشی تونل', 'Configure experimental tunnel'))),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => vpnAction('connect'),
                icon: const Icon(Icons.power_settings_new),
                label: Text(t('شروع آزمایش', 'Start test')))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(
                onPressed: () => vpnAction('disconnect'),
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(t('قطع', 'Stop')))),
            ]),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => vpnAction('status'),
              icon: const Icon(Icons.refresh), label: Text(t('بررسی وضعیت', 'Refresh status'))),
            const SizedBox(height: 7),
            if (vpnError != null) Text(vpnError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)),
          ])),
        const SizedBox(height: 12),
        _note(t('هشدار: تونل آزمایشی هنوز روی آیفون تست نشده است. '
          'امکان قطع شدن اینترنت و حلقه ترافیک وجود دارد. فقط برای آزمون '
          'روی دستگاه شخصی دارای مجوز Network Extension استفاده کن.',
          'Warning: the experimental tunnel has not been tested on-device. '
          'Internet loss and routing loops are possible. Only use on a '
          'test device provisioned for Network Extension.')),
        const SizedBox(height: 18),
      ],
      _section(t('درباره', 'About')),
      const SizedBox(height: 10),
      _settingsCard([
        _line(Icons.apps_outlined, 'Application', 'AkadVPN'),
        _line(Icons.developer_mode_outlined, 'Build', 'Investor UI Demo'),
        _line(Icons.info_outline, t('وضعیت', 'Status'),
          t('در حال توسعه', 'In development')),
      ]),
      const SizedBox(height: 16),
      _note(t('تنظیمات صرفاً نمایشی و موقت هستند؛ '
        'این نسخه تونل VPN فعال نمی‌کند.',
        'Settings are temporary UI previews. No VPN tunnel is activated.')),
    ]);

  Widget _settingsCard(List<Widget> children) =>
    Container(padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: panel,
        borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Divider(color: Colors.white.withValues(alpha: .06), height: 1),
        ],
      ]));

  Widget _switch(IconData icon, String label, bool value,
    ValueChanged<bool> change) => Row(children: [
      Icon(icon, size: 20, color: cyan),
      const SizedBox(width: 11),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
      Transform.scale(scale: .84,
        child: Switch(value: value, activeThumbColor: cyan, onChanged: change)),
    ]);

  Widget _line(IconData icon, String title, String value) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Icon(icon, color: cyan, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(title,
          style: const TextStyle(color: muted, fontSize: 11))),
        Flexible(child: Text(value, textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
      ]));

  Widget _metric(IconData icon, String label, String value) =>
    Container(height: 110, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: panel,
        borderRadius: BorderRadius.circular(19)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: cyan, size: 21),
        const Spacer(),
        Text(label, style: const TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 3),
        FittedBox(fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800))),
      ]));

  Widget _section(String title, [String? action, VoidCallback? onTap]) =>
    Row(children: [
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      const Spacer(),
      if (action != null) InkWell(onTap: onTap,
        child: Text(action, style: const TextStyle(color: cyan, fontSize: 12))),
    ]);

  Widget _chip(String name) => InkWell(
    onTap: () => setState(() => filter = name),
    borderRadius: BorderRadius.circular(11),
    child: Container(padding: const EdgeInsets.symmetric(
      horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: filter == name ? cyan.withValues(alpha: .15) : panel,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: filter == name ?
          cyan.withValues(alpha: .48) : Colors.transparent)),
      child: Text(name, style: TextStyle(fontSize: 11, fontFamily: 'Inter',
        fontWeight: FontWeight.w700, color: filter == name ? cyan : muted))));

  Widget _primary(String title, IconData icon, VoidCallback onTap) =>
    SizedBox(width: double.infinity,
      child: FilledButton.icon(onPressed: onTap,
        icon: Icon(icon, color: bg),
        label: Text(title, style: const TextStyle(color: bg,
          fontSize: 14, fontWeight: FontWeight.w800)),
        style: FilledButton.styleFrom(backgroundColor: cyan,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15)))));

  Widget _note(String text) =>
    Container(padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: cyan.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cyan.withValues(alpha: .17))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.info_outline_rounded, color: cyan, size: 17),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(
          fontSize: 10.5, color: muted, height: 1.6))),
      ]));

  Widget _navigation() {
    final labels = persian
      ? ['خانه', 'سرورها', 'آمار', 'تنظیمات']
      : ['Home', 'Locations', 'Insights', 'Settings'];
    final icons = [Icons.home_outlined, Icons.public_rounded,
      Icons.bar_chart_rounded, Icons.tune_rounded];
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
      decoration: BoxDecoration(color: const Color(0xFF0B1E3B),
        border: Border(top: BorderSide(
          color: Colors.white.withValues(alpha: .07)))),
      child: Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(child: InkWell(
            onTap: () => setState(() => tab = i),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: i == tab ? cyan.withValues(alpha: .11) : Colors.transparent,
                borderRadius: BorderRadius.circular(14)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icons[i], size: 22, color: i == tab ? cyan : muted),
                const SizedBox(height: 5),
                Text(labels[i], style: TextStyle(fontSize: 10,
                  fontWeight: i == tab ? FontWeight.w800 : FontWeight.w500,
                  color: i == tab ? cyan : muted)),
              ])))),
      ]),
    );
  }
}
