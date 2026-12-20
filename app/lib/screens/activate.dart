import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/art.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'profile.dart';
import 'routine.dart';
import 'shop.dart';

/// What a box's QR code holds.
String boxQrData(String code) => 'KASHAYAM:$code';

/// The activation code inside a scanned QR code or typed text; null when it is not a Kashayam box code.
String? boxCodeFrom(String raw) {
  var v = raw.trim().toUpperCase();
  if (v.startsWith('KASHAYAM:')) v = v.substring(9);
  v = v.replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^[A-Z0-9]{8}$').hasMatch(v) ? v : null;
}

/// Box activation: point the camera at the QR code on the box, or type the printed code.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  /// Automated tests have no camera, so they turn it off.
  static bool useCamera = true;

  @override
  State<ScanScreen> createState() => _ScanState();
}

class _ScanState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  late final _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late final MobileScannerController? _camera = ScanScreen.useCamera ? MobileScannerController(formats: const [BarcodeFormat.qrCode], detectionSpeed: DetectionSpeed.noDuplicates) : null;
  bool _torch = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _line.dispose();
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || !mounted) return;
    final raw = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (raw == null) return;
    _busy = true;
    final code = boxCodeFrom(raw);
    final error = code == null ? 'This is not a Kashayam box code.' : AppScope.read(context).activationError(code);
    if (error != null) {
      setState(() => _message = error);
      await Future<void>.delayed(const Duration(seconds: 3));
      _busy = false;
      if (mounted) setState(() => _message = null);
      return;
    }
    HapticFeedback.mediumImpact();
    final navigator = Navigator.of(context);
    await navigator.push(MaterialPageRoute<void>(builder: (_) => StartDateScreen(code: code!)));
    _busy = false;
  }

  Future<void> _toggleTorch() async {
    try {
      await _camera?.toggleTorch();
      if (mounted) setState(() => _torch = !_torch);
    } catch (_) {
      if (mounted) toast(context, 'The torch is not available right now.');
    }
  }

  Widget _problem(BuildContext context, MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      color: const Color(0xFF1B2620),
      padding: const EdgeInsets.all(26),
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.no_photography_rounded, color: Colors.white70, size: 46),
        const SizedBox(height: 12),
        Text(denied ? 'Camera permission is off' : 'The camera could not start', textAlign: TextAlign.center, style: ts(16, w8, Colors.white)),
        const SizedBox(height: 6),
        Text(denied ? 'Allow the camera for Kashayam in your phone’s settings, or type the code instead.' : 'Close other camera apps and try again, or type the code instead.', textAlign: TextAlign.center, style: ts(12.5, w5, Colors.white70, 1.45)),
        const SizedBox(height: 14),
        TextButton(onPressed: () async {
          try {
            await _camera?.stop();
            await _camera?.start();
          } catch (_) {}
        }, child: Text('Try again', style: ts(13.5, w8, C.leafLight))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final waiting = s.pendingSub;
    final ready = waiting != null && waiting.stage >= kOrderStages.length - 1;
    return AppPage(
      title: 'Activate your box',
      actions: [IconBox(_torch ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded, tooltip: 'Torch', onTap: _toggleTorch)],
      bottom: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (ready && kShowAdmin) PrimaryButton('Staff: use this order’s code', icon: Icons.qr_code_2_rounded, onTap: () => push(context, StartDateScreen(code: waiting.code))),
        if (ready) const SizedBox(height: 10),
        SoftButton('Enter activation code', icon: Icons.keyboard_outlined, onTap: () => push(context, const CodeEntryScreen())),
      ]),
      children: [
        AspectRatio(
          aspectRatio: .95,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(fit: StackFit.expand, children: [
              if (_camera != null)
                MobileScanner(controller: _camera, onDetect: _onDetect, errorBuilder: _problem, placeholderBuilder: (_) => const ColoredBox(color: Color(0xFF1B2620)))
              else
                const ColoredBox(color: Color(0xFF1B2620), child: Icon(Icons.qr_code_2_rounded, size: 130, color: Colors.white24)),
              IgnorePointer(
                child: Center(
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(children: [
                      CustomPaint(size: const Size(220, 220), painter: _Corners()),
                      AnimatedBuilder(animation: _line, builder: (_, _) => Positioned(top: 12 + _line.value * 190, left: 14, right: 14, child: Container(height: 3, decoration: BoxDecoration(color: C.leafLight, borderRadius: BorderRadius.circular(3), boxShadow: const [BoxShadow(color: C.leafLight, blurRadius: 12)])))),
                    ]),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: _message == null ? Colors.black.withValues(alpha: .5) : C.rose, borderRadius: BorderRadius.circular(16)),
                    child: Text(_message ?? 'Hold the QR code on your box inside the frame', textAlign: TextAlign.center, style: ts(12.5, w7, _message == null ? Colors.white : C.roseInk, 1.35)),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        if (!ready) ...[
          ArtBanner(
            tint: C.butter,
            motif: 4,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(waiting == null ? 'No box is waiting' : 'Your box is ${kOrderStages[waiting.stage].toLowerCase()}', style: ts(15.5, w8)),
              const SizedBox(height: 4),
              Text(waiting == null ? 'Order a box first, then scan it when it arrives.' : 'You can activate box ${waiting.id} once it is delivered.', style: ts(12.5, w6, C.muted, 1.4)),
              const SizedBox(height: 10),
              SoftButton(waiting == null ? 'See plans' : 'Track my box', textColor: C.green, height: 46, onTap: () => push(context, waiting == null ? const PlansScreen() : TrackingScreen(sub: waiting))),
            ]),
          ),
        ] else
          const NoteCard('No QR code to hand? Tap “Enter activation code” and type the code printed on your box.', color: C.mint, ink: C.green),
      ],
    );
  }
}

class _Corners extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 40.0;
    for (final (x, y, dx, dy) in [(0.0, 0.0, 1.0, 1.0), (s.width, 0.0, -1.0, 1.0), (0.0, s.height, 1.0, -1.0), (s.width, s.height, -1.0, -1.0)]) {
      canvas.drawPath(Path()
        ..moveTo(x + dx * l, y)
        ..lineTo(x, y)
        ..lineTo(x, y + dy * l), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CodeEntryScreen extends StatefulWidget {
  const CodeEntryScreen({super.key});
  @override
  State<CodeEntryScreen> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<CodeEntryScreen> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _verify() {
    final code = _c.text.toUpperCase();
    final error = AppScope.read(context).activationError(code);
    setState(() => _error = error);
    if (error == null) push(context, StartDateScreen(code: code));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Enter code',
      bottom: PrimaryButton('Verify & continue', onTap: _c.text.length == 8 ? _verify : null),
      children: [
        ArtBanner(
          motif: 5,
          child: Row(children: [
            const LeafBadge(Icons.confirmation_number_rounded, size: 52),
            const SizedBox(width: 12),
            Expanded(child: Text('Type the 8-character code from your box.', style: ts(14.5, w8, C.ink, 1.35))),
          ]),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _c,
          autofocus: true,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          style: ts(26, w8).copyWith(letterSpacing: 6),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(8), TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase()))],
          decoration: InputDecoration(hintText: '••••••••', errorText: _error, errorMaxLines: 3),
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 14),
        const NoteCard('You can also find your code on the order’s tracking screen once the box is delivered.', color: C.mint, ink: C.green),
      ],
    );
  }
}

class StartDateScreen extends StatefulWidget {
  const StartDateScreen({super.key, required this.code});
  final String code;
  @override
  State<StartDateScreen> createState() => _StartDateState();
}

class _StartDateState extends State<StartDateScreen> {
  int _choice = 1; // 0 today, 1 tomorrow, 2 custom
  DateTime? _custom;

  DateTime get _date {
    final now = Subscription.dateOnly(DateTime.now());
    return _choice == 0 ? now : (_choice == 1 ? Subscription.addDays(now, 1) : (_custom ?? now));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = s.subs.where((x) => x.code == widget.code).firstOrNull;
    if (sub == null) return const AppPage(title: 'Start date', children: [NoteCard('Box not found.')]);
    final end = Subscription.addDays(_date, sub.days - 1);

    Widget option(int i, String title, String detail, IconData icon, Color tint, Color ink) => AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 24,
          color: tint,
          shadow: false,
          border: _choice == i ? C.green : Colors.transparent,
          onTap: () async {
            if (i == 2) {
              final today = Subscription.dateOnly(DateTime.now());
              final d = await showDatePicker(context: context, initialDate: _custom ?? Subscription.addDays(today, 2), firstDate: today, lastDate: Subscription.addDays(today, 90));
              if (d == null) return;
              _custom = d;
            }
            if (mounted) setState(() => _choice = i);
          },
          child: Row(children: [LeafBadge(icon, size: 46, ink: ink), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(15, w8)), Text(detail, style: ts(12.5, w6, C.muted))])), Icon(_choice == i ? Icons.check_circle_rounded : Icons.circle_outlined, color: _choice == i ? C.green : Colors.black26)]),
        );

    final now = DateTime.now();
    return AppPage(
      title: 'Set your start date',
      bottom: PrimaryButton('Start my routine', icon: Icons.check_rounded, onTap: () {
        final error = s.activate(widget.code, _date);
        if (error != null) {
          toast(context, error);
          return;
        }
        Navigator.of(context).popUntil((r) => r.isFirst);
        push(context, WeekPlanScreen(sub: sub));
        toast(context, 'Your routine is ready 🌿');
      }),
      children: [
        Text('When would you like to start your Kashayam routine?', style: ts(17, w8, C.ink, 1.35)),
        const SizedBox(height: 16),
        option(0, 'Start today', fmtShort(now), Icons.today_rounded, C.peach, C.peachInk),
        option(1, 'Start tomorrow', fmtShort(Subscription.addDays(Subscription.dateOnly(now), 1)), Icons.event_rounded, C.butter, C.butterInk),
        option(2, 'Pick a date', _custom == null ? 'Any day in the next 90 days' : fmtShort(_custom!), Icons.calendar_month_rounded, C.lavender, C.lavenderInk),
        ArtBanner(motif: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${sub.days}-day routine · ${sub.cups} cups a day', style: ts(14.5, w8)), const SizedBox(height: 4), Text('Runs from ${fmtDate(_date)} to ${fmtDate(end)}.', style: ts(13, w6))])),
        if (_choice == 0) const Padding(padding: EdgeInsets.only(top: 12), child: NoteCard('Cups whose time has already passed today will show as not marked. You can still log them.', color: C.butter, ink: C.butterInk)),
      ],
    );
  }
}
