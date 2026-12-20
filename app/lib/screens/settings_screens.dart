import 'package:flutter/material.dart' hide Focus;

import '../core/art.dart';
import '../core/i18n.dart';
import '../core/jute.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'herbs.dart';
import 'notification_screens.dart';
import 'onboarding.dart';
import 'profile.dart';

/// Settings, grouped into a few clear cards.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    void doc(DocScreen page) => push(context, page);
    return AppPage(title: s.t('settings'), children: [
      ArtBanner(
        motif: 3,
        child: Row(children: [
          const LeafBadge(Icons.tune_rounded, size: 54),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Make it yours', style: ts(17, w8)), Text('Language, reminders and your data', style: ts(12.5, w6, C.muted))])),
        ]),
      ),
      const SectionTitle('Preferences'),
      MenuCard([
        MenuItem(Icons.language_rounded, s.t('language'), () => push(context, const LanguageScreen()), subtitle: kLanguages[s.lang]!),
        MenuItem(Icons.notifications_active_rounded, s.t('reminders'), () => push(context, const ReminderScreen()), subtitle: s.remindersOn ? 'On for your cup times' : 'Off', tint: C.peach),
      ]),
      const SectionTitle('Health and your data'),
      MenuCard([
        MenuItem(Icons.health_and_safety_rounded, 'Health and food information', () => doc(DocScreen.health), subtitle: 'What Kashayam is, and what it is not', tint: C.rose),
        MenuItem(Icons.lock_rounded, 'Your privacy', () => doc(DocScreen.privacy), subtitle: 'What is kept, and where', tint: C.sky),
        MenuItem(Icons.handshake_rounded, 'Terms of use', () => doc(DocScreen.terms), subtitle: 'Using the app', tint: C.lavender),
      ]),
      const SectionTitle('More'),
      MenuCard([
        MenuItem(Icons.eco_rounded, 'About Kashayam', () => push(context, const AboutScreen()), subtitle: 'Thanks and credits', tint: C.butter),
      ]),
      const SectionTitle('Account'),
      MenuCard([
        MenuItem(Icons.logout_rounded, s.account == 'guest' ? 'Log in' : 'Log out', () => logOutUser(context), subtitle: s.account == 'guest' ? 'Use your mobile number' : 'Your details stay on this phone', tint: C.peach),
        MenuItem(Icons.delete_forever_rounded, 'Delete all app data', () async {
          if (await confirm(context, 'Delete everything?', 'This erases every account on this phone, including orders, check-ins and admin changes. It cannot be undone.', yes: 'Delete', danger: true) && context.mounted) {
            final nav = Navigator.of(context);
            await s.resetAll();
            nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const IntroScreen()), (_) => false);
          }
        }, subtitle: 'Cannot be undone', danger: true),
      ]),
    ]);
  }
}

/// A short legal or information page, set out as a few cards that are easy to scan.
class DocScreen extends StatelessWidget {
  const DocScreen({super.key, required this.title, required this.intro, required this.icon, required this.tint, required this.motif, required this.points});
  final String title, intro;
  final IconData icon;
  final Color tint;
  final int motif;
  final List<(IconData, String, String)> points;

  static const health = DocScreen(title: 'Health and food', intro: 'Kashayam is a food drink for a daily routine.', icon: Icons.health_and_safety_rounded, tint: C.rose, motif: 1, points: [
    (Icons.local_cafe_rounded, 'Not a medicine', 'Kashayam is not a medicine and is not intended to diagnose, treat, cure or prevent any disease.'),
    (Icons.menu_book_rounded, 'For learning', 'Herb information is for general learning. Traditional use is not proof of a health benefit.'),
    (Icons.medical_services_rounded, 'Ask a professional', 'Ask a healthcare professional about your own situation.'),
    (Icons.inventory_2_rounded, 'Read the label', 'Check each product label for ingredients, storage and expiry details.'),
  ]);

  static const privacy = DocScreen(title: 'Your privacy', intro: 'Your details stay on this phone.', icon: Icons.lock_rounded, tint: C.sky, motif: 6, points: [
    (Icons.phone_android_rounded, 'Kept on your phone', 'Your profile, safety answers, addresses, orders, check-ins, photos and feedback are stored only on this phone. The app has no account server and does not upload them.'),
    (Icons.photo_camera_rounded, 'Camera', 'The camera is used only when you scan your box or take a photo. Scanning pictures are not saved.'),
    (Icons.open_in_new_rounded, 'Links', 'Opening a reference link uses your web browser.'),
    (Icons.delete_forever_rounded, 'Erase any time', 'Use “Delete all app data” in Settings, or uninstall the app.'),
  ]);

  static const terms = DocScreen(title: 'Terms of use', intro: 'Kashayam helps you plan and follow a herbal drink routine.', icon: Icons.handshake_rounded, tint: C.lavender, motif: 5, points: [
    (Icons.info_rounded, 'No medical advice', 'Nothing in the app is medical advice. Kashayam drinks are not medicines and are not meant to diagnose, treat, cure or prevent any disease.'),
    (Icons.people_alt_rounded, 'Check first', 'Consult a qualified healthcare professional before using any herbal product, especially if you are pregnant, breastfeeding, under 18, taking medicines or living with a health condition.'),
    (Icons.pan_tool_rounded, 'Stop if unwell', 'Stop using a product if you feel unwell.'),
    (Icons.payments_rounded, 'Payments', 'No payment is collected inside the app.'),
  ]);

  @override
  Widget build(BuildContext context) => AppPage(title: title, children: [
        ArtBanner(
          tint: tint,
          motif: motif,
          padding: const EdgeInsets.fromLTRB(16, 20, 90, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [LeafBadge(icon, size: 56, ink: tint == C.rose ? C.roseInk : (tint == C.sky ? C.skyInk : C.lavenderInk)), const SizedBox(height: 12), Text(intro, style: ts(17, w8, C.ink, 1.35))]),
        ),
        const SizedBox(height: 12),
        for (final p in points)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LeafBadge(p.$1, size: 42, color: tint, ink: tint == C.rose ? C.roseInk : (tint == C.sky ? C.skyInk : C.lavenderInk)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.$2, style: ts(14.5, w8)), const SizedBox(height: 3), Text(p.$3, style: ts(12.5, w5, C.muted, 1.5))])),
            ]),
          ),
      ]);
}

/// About the app, with the credits and software licences that must be available.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => AppPage(title: 'About', children: [
        ArtBanner(
          motif: 2,
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF6EBD3), Color(0xFFEBD9B6)]),
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          child: Column(children: [
            const JutePouch(width: 150),
            const SizedBox(height: 8),
            Text('Kashayam', style: ts(24, w8, C.greenDark)),
            Text('Herbal powder sachets and a gentle daily routine', textAlign: TextAlign.center, style: ts(12.5, w6, const Color(0xFF6E5430))),
          ]),
        ),
        const SectionTitle('Credits'),
        MenuCard([
          MenuItem(Icons.photo_library_rounded, 'Photo and text credits', () => push(context, const CreditsScreen()), subtitle: 'The people behind the herb photos'),
          MenuItem(Icons.code_rounded, 'Software notices', () => showLicensePage(context: context, applicationName: 'Kashayam'), subtitle: 'Open-source software used in the app', tint: C.lavender),
        ]),
      ]);
}

/// Who took each herb photo. The licences require this credit.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final items = [for (final h in s.herbs) for (final p in h.photos) if (p.source.isNotEmpty) (h, p)];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const Header(title: 'Photo credits'),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, kPad),
              itemCount: items.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return ArtBanner(
                    motif: 7,
                    tint: C.butter,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Text('Photos come from iNaturalist and Wikimedia Commons under reusable licences and were resized and may be cropped on screen. Plant descriptions come from Wikipedia (CC BY-SA 4.0). Plant families come from GBIF. The jute pouch uses the “Hessian 230” weave photo by Rico Cilliers and colormass (Poly Haven, CC0). Font: Plus Jakarta Sans (SIL OFL).', style: ts(12.5, w6, C.ink, 1.55)),
                  );
                }
                final (h, p) = items[i - 1];
                return AppCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  radius: 20,
                  shadow: false,
                  padding: const EdgeInsets.all(10),
                  onTap: () => openLink(context, p.source),
                  child: Row(children: [
                    Photo(p.file, width: 52, height: 52, radius: 16, cacheWidth: 160),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${h.name} · ${p.label}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w8)), Text('${p.credit} · ${p.licence} · ${p.provider}', maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(11, w5, C.muted, 1.35))])),
                  ]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
