import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/art.dart';
import '../core/i18n.dart';
import '../core/progress.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/files.dart';
import 'activate.dart';
import 'admin.dart';
import 'notification_screens.dart';
import 'herbs.dart';
import 'home.dart';
import 'sachets.dart';
import 'settings_screens.dart';
import 'onboarding.dart';
import 'shop.dart';

export 'settings_screens.dart' show SettingsScreen, CreditsScreen, AboutScreen;

/// Public store builds must pass --dart-define=SHOW_ADMIN=false until staff logins exist.
const bool kShowAdmin = bool.fromEnvironment('SHOW_ADMIN', defaultValue: true);

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = s.activeSub ?? s.pendingSub;
    final cupsDone = s.checkins.values.where((c) => c.status == CheckStatus.done).length;
    final streak = s.activeSub == null ? 0 : s.progress(s.activeSub!).streak;

    Widget stat(String value, String label, IconData icon) => Expanded(
          child: Column(children: [
            Icon(icon, size: 17, color: Colors.white70),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: ts(19, w8, Colors.white))),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10.5, w6, Colors.white70)),
          ]),
        );

    return ListView(padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 28), children: [
      Text(s.t('profile'), style: ts(24, w8)),
      const SizedBox(height: 12),
      // who you are, and how far you have come
      AppCard(
        padding: EdgeInsets.zero,
        radius: 30,
        color: C.green,
        onTap: () => push(context, const ProfileForm(setup: false)),
        child: ArtBanner(
          radius: 30,
          motif: 1,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3F9E75), C.greenDark]),
          child: Column(children: [
            Row(children: [
              Semantics(
                button: true,
                label: 'Change profile photo',
                child: GestureDetector(
                  onTap: () => showPhotoSheet(context),
                  child: Stack(clipBehavior: Clip.none, children: [
                    Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: Colors.white, borderRadius: leafCorners(86)), child: ClipRRect(borderRadius: leafCorners(80), child: Avatar(s.profile, size: 80))),
                    const Positioned(right: -4, bottom: -4, child: CircleAvatar(radius: 15, backgroundColor: C.ink, child: Icon(Icons.photo_camera_rounded, size: 16, color: Colors.white))),
                  ]),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.profile.name.isEmpty ? 'Your name' : s.profile.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(20, w8, Colors.white, 1.2)),
                  const SizedBox(height: 2),
                  Text(s.profile.phone.isEmpty ? 'Add your details' : '+91 ${s.profile.phone}', style: ts(12.5, w6, Colors.white70)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(12)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.edit_rounded, size: 13, color: Colors.white), const SizedBox(width: 5), Text('Edit profile', style: ts(11.5, w8, Colors.white))]),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .13), borderRadius: BorderRadius.circular(20)),
              child: MediaQuery.withNoTextScaling(child: Row(children: [stat('$cupsDone', 'cups enjoyed', Icons.local_cafe_rounded), stat('$streak', 'day streak', Icons.local_fire_department_rounded), stat('${s.points}', 'points', Icons.stars_rounded)])),
            ),
          ]),
        ),
      ),
      if (sub != null) ...[
        const SizedBox(height: 12),
        AppCard(
          radius: 28,
          padding: const EdgeInsets.all(12),
          onTap: () => push(context, TrackingScreen(sub: sub)),
          child: Row(children: [
            SizedBox(width: 96, height: 76, child: PlanBox(count: sub.cups, images: boxImages(s, sub))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${sub.planName} box', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15.5, w8)),
                Text(sub.startDate == null ? kOrderStages[sub.stage] : '${sub.cups} cups a day · till ${fmtShort(sub.endDate!)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, w6, C.muted)),
                const SizedBox(height: 7),
                SegmentBar(sub.startDate == null ? [for (var i = 0; i < kOrderStages.length; i++) i <= sub.stage ? 1 : 0] : weekParts(s, sub)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.muted),
          ]),
        ),
      ],
      const SectionTitle('My routine'),
      TileGrid([
        ArtTile(motif: 0, tint: C.mint, icon: Icons.inventory_2_rounded, title: 'Boxes and orders', subtitle: s.subs.isEmpty ? 'Nothing yet' : '${s.subs.length} ${s.subs.length == 1 ? 'order' : 'orders'}', onTap: () => push(context, const OrdersScreen())),
        ArtTile(motif: 4, tint: C.peach, icon: Icons.qr_code_scanner_rounded, title: 'Activate a box', subtitle: 'Scan or type the code', onTap: () => push(context, const ScanScreen())),
        ArtTile(motif: 2, tint: C.butter, icon: Icons.local_cafe_rounded, title: 'Cups and timings', subtitle: '${s.slots.length} cups a day', onTap: () => push(context, const CupsScreen(setup: false))),
        ArtTile(motif: 3, tint: C.rose, icon: Icons.favorite_rounded, title: 'Wellness and safety', subtitle: s.focus.map((f) => focusById(f).title).join(', '), onTap: () => push(context, const FocusScreen(setup: false))),
        ArtTile(motif: 5, tint: C.lavender, icon: Icons.notifications_active_rounded, title: s.t('reminders'), subtitle: s.remindersOn ? 'On' : 'Off', onTap: () => push(context, const ReminderScreen())),
        ArtTile(motif: 7, tint: C.sky, icon: Icons.flight_takeoff_rounded, title: 'Pause and travel', subtitle: 'Hold your routine', onTap: () => push(context, const PauseScreen())),
      ]),
      const SectionTitle('My account'),
      MenuCard([
        MenuItem(Icons.location_on_rounded, 'Saved addresses', () => push(context, const AddressScreen()), subtitle: s.addresses.isEmpty ? 'Add where your box should go' : '${s.addresses.length} saved', tint: C.sky),
        MenuItem(Icons.card_giftcard_rounded, 'Refer and rewards', () => push(context, const RewardsScreen()), subtitle: '${s.points} points', tint: C.butter),
        MenuItem(Icons.autorenew_rounded, 'Renew or upgrade', () => push(context, const PlansScreen()), subtitle: 'See all plans', tint: C.lavender),
        MenuItem(Icons.language_rounded, s.t('language'), () => push(context, const LanguageScreen()), subtitle: kLanguages[s.lang]!),
      ]),
      const SectionTitle('Support'),
      MenuCard([
        MenuItem(Icons.support_agent_rounded, 'Help and FAQs', () => push(context, const HelpScreen()), subtitle: 'Quick answers', tint: C.sky),
        MenuItem(Icons.rate_review_rounded, 'Feedback and rating', () => push(context, const FeedbackScreen()), subtitle: 'Tell us what you think', tint: C.peach),
        MenuItem(Icons.settings_rounded, s.t('settings'), () => push(context, const SettingsScreen()), subtitle: 'Privacy, terms and more', tint: C.lavender),
        if (kShowAdmin) MenuItem(Icons.admin_panel_settings_rounded, 'Admin panel', () => push(context, const AdminGate()), subtitle: 'For the business team'),
      ]),
      const SizedBox(height: 14),
      SoftButton(s.account == 'guest' ? 'Log in with your number' : 'Log out', icon: Icons.logout_rounded, color: C.rose, textColor: C.roseInk, onTap: () => logOutUser(context)),
      const SizedBox(height: 8),
      Text(s.account == 'guest' ? 'You are browsing as a guest.' : 'Signed in as +91 ${s.account}', textAlign: TextAlign.center, style: ts(11.5, w6, C.muted)),
    ]);
  }
}

Future<void> logOutUser(BuildContext context) async {
  final s = AppScope.read(context);
  final guest = s.account == 'guest';
  if (!await confirm(context, guest ? 'Log in?' : 'Log out?', guest ? 'Sign in with your mobile number.' : 'Your routine and details stay saved on this phone for +91 ${s.account}. Reminders stop until you log in again.', yes: guest ? 'Continue' : 'Log out')) return;
  if (!context.mounted) return;
  final nav = Navigator.of(context);
  await s.logout();
  nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
}

/// Take, choose or remove the profile photo.
void showPhotoSheet(BuildContext context) {
  final host = context;
  showModalBottomSheet(
    context: context,
    builder: (sheet) {
      final s = AppScope.of(sheet);
      Future<void> pick(ImageSource source) async {
        Navigator.pop(sheet);
        try {
          final x = await ImagePicker().pickImage(source: source, maxWidth: 800, imageQuality: 82, preferredCameraDevice: CameraDevice.front);
          if (x == null) return;
          s.profile.photo = await keepImage(x.path, 'profile');
          s.save();
        } catch (_) {
          if (host.mounted) toast(host, source == ImageSource.camera ? 'Could not open the camera.' : 'Could not open your photos.');
        }
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Avatar(s.profile, size: 96)),
            const SizedBox(height: 14),
            PrimaryButton('Take a photo', icon: Icons.photo_camera_rounded, onTap: () => pick(ImageSource.camera)),
            const SizedBox(height: 10),
            SoftButton('Choose from gallery', icon: Icons.photo_library_outlined, onTap: () => pick(ImageSource.gallery)),
            if (s.profile.photo.isNotEmpty) ...[
              const SizedBox(height: 10),
              SoftButton('Remove photo', icon: Icons.delete_outline_rounded, textColor: C.roseInk, onTap: () {
                s.profile.photo = '';
                s.save();
                Navigator.pop(sheet);
              }),
            ],
          ]),
        ),
      );
    },
  );
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: SafeArea(child: Column(children: [Header(title: ''), Expanded(child: LanguageList())])));
}

class PauseScreen extends StatefulWidget {
  const PauseScreen({super.key});
  @override
  State<PauseScreen> createState() => _PauseState();
}

class _PauseState extends State<PauseScreen> {
  DateTimeRange? _range;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = s.activeSub;
    if (sub == null) return const AppPage(title: 'Pause & travel mode', children: [NoteCard('You can pause once a routine is active.', color: C.mint, ink: C.green)]);
    final today = Subscription.dateOnly(DateTime.now());
    DateTime? newEnd;
    if (_range != null) {
      final copy = Subscription.fromJson(sub.toJson())..pauses = [...sub.pauses, _range!];
      newEnd = copy.endDate;
    }
    return AppPage(
      title: 'Pause & travel mode',
      bottom: PrimaryButton('Confirm pause', onTap: _range == null
          ? null
          : () {
              s.pause(sub, _range!);
              setState(() => _range = null);
              toast(context, 'Routine paused for those days');
            }),
      children: [
        ArtBanner(
          tint: C.sky,
          motif: 7,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const LeafBadge(Icons.flight_takeoff_rounded, size: 52, ink: C.skyInk),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Travelling?', style: ts(16, w8)), const SizedBox(height: 3), Text('Reminders stop and your end date moves forward, so no sachet day is lost. Check your sachets stay within their expiry date.', style: ts(12.5, w6, C.muted, 1.45))])),
          ]),
        ),
        const SizedBox(height: 14),
        SoftButton(_range == null ? 'Choose dates' : '${fmtDate(_range!.start)} to ${fmtDate(_range!.end)}', icon: Icons.date_range_rounded, onTap: () async {
          final r = await showDateRangePicker(context: context, firstDate: today, lastDate: Subscription.addDays(today, 180), initialDateRange: _range);
          if (r == null) return;
          if (sub.pauses.any((p) => !r.start.isAfter(p.end) && !r.end.isBefore(p.start))) {
            if (context.mounted) toast(context, 'Those dates overlap an existing pause.');
            return;
          }
          if (r.duration.inDays >= 60) {
            if (context.mounted) toast(context, 'A pause can be up to 60 days.');
            return;
          }
          setState(() => _range = r);
        }),
        if (newEnd != null) ...[const SizedBox(height: 12), AppCard(color: C.butter, shadow: false, child: Text('Your end date will move from ${fmtDate(sub.endDate!)} to ${fmtDate(newEnd)}.', style: ts(13.5, w7, C.ink, 1.4)))],
        if (sub.pauses.isNotEmpty) const SectionTitle('Your pauses'),
        for (final p in sub.pauses)
          AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            radius: 18,
            child: Row(children: [
              Expanded(child: Text('${fmtDate(p.start)} to ${fmtDate(p.end)}', style: ts(13.5, w7))),
              if (p.start.isAfter(today)) TextButton(onPressed: () => s.removePause(sub, p), child: Text('Cancel', style: ts(13, w8, C.roseInk))),
            ]),
          ),
      ],
    );
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final code = '${s.profile.firstName.toUpperCase().replaceAll(RegExp('[^A-Z]'), '')}KSH${s.profile.phone.length >= 4 ? s.profile.phone.substring(s.profile.phone.length - 4) : '0000'}';
    return AppPage(title: 'Refer & rewards', children: [
      ArtBanner(
        tint: C.butter,
        motif: 2,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        child: SizedBox(width: double.infinity, child: Column(children: [const LeafBadge(Icons.stars_rounded, size: 62, ink: C.butterInk), const SizedBox(height: 6), Text('${s.points}', style: ts(48, w8, C.ink, 1.1)), Text('reward points', style: ts(13, w7, C.muted))])),
      ),
      const SectionTitle('Your referral code'),
      AppCard(
        child: Row(children: [
          Expanded(child: Text(code, style: ts(20, w8, C.greenDark).copyWith(letterSpacing: 2))),
          IconBox(Icons.copy_rounded, tooltip: 'Copy code', color: C.mint, iconColor: C.green, onTap: () {
            Clipboard.setData(ClipboardData(text: 'Try Kashayam with my code $code'));
            toast(context, 'Invite message copied');
          }),
        ]),
      ),
      const SectionTitle('How to earn'),
      Row(children: [
        for (final (i, e) in const [(Icons.local_cafe_rounded, 'Check in a cup', '+5', C.mint), (Icons.shopping_bag_rounded, 'Place an order', '+50', C.peach), (Icons.qr_code_scanner_rounded, 'Activate a box', '+100', C.lavender)].indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 128,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(color: e.$4, borderRadius: BorderRadius.circular(24)),
              child: MediaQuery.withNoTextScaling(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [LeafBadge(e.$1, size: 40), const SizedBox(height: 6), Text(e.$3, style: ts(20, w8)), Text(e.$2, textAlign: TextAlign.center, maxLines: 2, style: ts(10.5, w7, C.muted, 1.2))])),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 10),
      const NoteCard('3 points = ₹1 off at checkout, up to 10% of the box.', color: C.butter, ink: C.butterInk),
    ]);
  }
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpState();
}

class _HelpState extends State<HelpScreen> {
  String _q = '';
  static const _faqs = [
    ('Preparation', 'How do I prepare a cup?', 'Empty one powder sachet into a cup, add the hot water shown in the brew guide, stir, cover for the rest time, stir again, let it cool to a comfortable temperature and sip.'),
    ('Preparation', 'Can I take two sachets if I missed one?', 'No. Do not double up. Log the missed cup as skipped and continue with your next one.'),
    ('Safety', 'Is Kashayam a medicine?', 'No. It is a food routine. It does not diagnose, treat or cure any disease. Never stop or change prescribed medicine without your doctor.'),
    ('Safety', 'I feel unwell after a cup. What should I do?', 'Stop using it and contact a healthcare professional. For trouble breathing, swelling, fainting or chest pain, get emergency care (India: 112).'),
    ('Subscription', 'When does my routine start?', 'On the date you choose when you activate your delivered box, not on the day you order.'),
    ('Subscription', 'Why do herbs change every week?', 'We rotate herbs for variety. A herb is not repeated for several weeks where enough blends are available.'),
    ('Subscription', 'Can I choose 2 cups instead of 3?', 'Yes. Pick 2 or 3 cups before ordering. Your box and price follow your choice.'),
    ('Delivery', 'My box is damaged or sachets are missing.', 'Open My boxes & orders, choose Report issue, and add a photo.'),
    ('App', 'Where is my data kept?', 'Your details stay on this phone. Uninstalling the app or clearing its data deletes them.'),
  ];
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = _faqs.where((f) => _q.isEmpty || '${f.$1} ${f.$2} ${f.$3}'.toLowerCase().contains(_q.toLowerCase())).toList();
    return AppPage(title: 'Help & FAQs', children: [
      ArtBanner(
        tint: C.lavender,
        motif: 5,
        margin: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          const LeafBadge(Icons.support_agent_rounded, size: 54, ink: C.lavenderInk),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('How can we help?', style: ts(17, w8)), Text('Brewing, safety, boxes and delivery', style: ts(12.5, w6, C.muted))])),
        ]),
      ),
      TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Search help', prefixIcon: Icon(Icons.search_rounded))),
      const SizedBox(height: 12),
      for (final f in list)
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          radius: 18,
          shadow: false,
          padding: EdgeInsets.zero,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: ValueKey(f.$2),
              title: Text(f.$2, style: ts(13.5, w8)),
              subtitle: Text(f.$1, style: ts(11, w6, C.green)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              expandedAlignment: Alignment.centerLeft,
              children: [Text(f.$3, style: ts(13, w5, C.ink, 1.5))],
            ),
          ),
        ),
      const SectionTitle('Still need help?'),
      SoftButton('Preparation guide', icon: Icons.timer_outlined, onTap: () => push(context, const BlendListScreen())),
      const SizedBox(height: 8),
      SoftButton('Report a box problem', icon: Icons.report_gmailerrorred_rounded, onTap: () => push(context, s.subs.isEmpty ? const OrdersScreen() : ReportIssueScreen(orderId: s.subs.first.id))),
      const SizedBox(height: 10),
    ]);
  }
}

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackState();
}

class _FeedbackState extends State<FeedbackScreen> {
  final Map<String, int> _stars = {};
  final _text = TextEditingController();
  String _photo = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(
      title: 'Share your experience',
      bottom: PrimaryButton('Submit feedback', onTap: _stars['Overall'] == null
          ? null
          : () {
              s.feedback.add({'at': DateTime.now().toIso8601String(), 'stars': _stars, 'text': _text.text.trim(), 'photo': _photo});
              s.save();
              Navigator.pop(context);
              toast(context, 'Thank you! Saved on this phone.');
            }),
      children: [
        ArtBanner(
          tint: C.peach,
          motif: 3,
          margin: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            const LeafBadge(Icons.favorite_rounded, size: 52, ink: C.peachInk),
            const SizedBox(width: 12),
            Expanded(child: Text('Tell us how your Kashayam routine feels.', style: ts(14.5, w8, C.ink, 1.35))),
          ]),
        ),
        AppCard(
          child: Column(children: [
            for (final k in const ['Overall', 'Packaging', 'Ease of preparation', 'Taste', 'Delivery', 'App'])
              Row(children: [
                Expanded(child: Text(k, style: ts(13.5, w7))),
                for (var i = 1; i <= 5; i++)
                  InkResponse(onTap: () => setState(() => _stars[k] = i), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7), child: Icon(i <= (_stars[k] ?? 0) ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFF2B233), size: 27))),
              ]),
          ]),
        ),
        const SizedBox(height: 12),
        TextField(controller: _text, minLines: 4, maxLines: 6, decoration: const InputDecoration(hintText: 'Tell us what you think')),
        const SizedBox(height: 12),
        Row(children: [
          if (_photo.isNotEmpty) Padding(padding: const EdgeInsets.only(right: 10), child: Photo(_photo, width: 70, height: 70)),
          IconBox(Icons.add_photo_alternate_outlined, size: 56, tooltip: 'Add photo', onTap: () async {
            try {
              final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 75);
              if (x == null) return;
              final saved = await keepImage(x.path, 'feedback');
              if (mounted) setState(() => _photo = saved);
            } catch (_) {
              if (context.mounted) toast(context, 'Could not add the photo.');
            }
          }),
        ]),
      ],
    );
  }
}
