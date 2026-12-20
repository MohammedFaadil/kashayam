import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/speech.dart';

/// Powder preparation guide with a resting timer. Works for a scheduled cup or just a blend.
class BrewScreen extends StatefulWidget {
  const BrewScreen({super.key, this.sub, this.day, this.slot, this.blendId});
  final Subscription? sub;
  final int? day, slot;
  final String? blendId;
  @override
  State<BrewScreen> createState() => _BrewState();
}

class _BrewState extends State<BrewScreen> {
  Timer? _timer;
  DateTime? _endsAt; // wall-clock based, so it stays right if the app is backgrounded
  Duration? _left;
  int _step = 0;

  Blend? _blend(AppState s) => s.blend(widget.blendId ?? widget.sub?.blendFor(widget.day!, widget.slot!));

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _running => _endsAt != null;

  void _start(Duration total) {
    final remaining = (_left == null || _left == Duration.zero) ? total : _left!;
    _endsAt = DateTime.now().add(remaining);
    _left = remaining;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final r = _endsAt!.difference(DateTime.now());
      if (r <= Duration.zero) {
        _timer?.cancel();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        setState(() {
          _endsAt = null;
          _left = Duration.zero;
          _step = 3;
        });
      } else {
        setState(() => _left = r);
      }
    });
    setState(() => _step = 2);
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _endsAt = null);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _endsAt = null;
      _left = null;
      _step = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final blend = _blend(s);
    if (blend == null) {
      return const AppPage(title: 'Brew guide', children: [NoteCard('No blend is assigned to this cup.')]);
    }
    final total = Duration(minutes: blend.restMinutes);
    final left = _left ?? total;
    final fraction = total.inMilliseconds == 0 ? 1.0 : 1 - left.inMilliseconds / total.inMilliseconds;
    final secs = (left.inMilliseconds / 1000).ceil();
    final clock = '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    final slot = widget.sub == null ? null : widget.sub!.slots[widget.slot!];
    final steps = [
      ('Open one sachet', 'Check the label says ${s.blendName(blend)}, then empty the powder into a cup.'),
      ('Add hot water', 'Pour ${blend.waterMl} ml of hot water over the powder and stir well. Take care: hot water can scald.'),
      ('Let it rest', 'Cover the cup for ${blend.restMinutes} minutes, then stir once more.'),
      ('Sip warm', 'Let it cool to a comfortable temperature before drinking. Stop and seek advice if you feel unwell.'),
    ];
    final herbs = blend.herbIds.map(s.herb).whereType<Herb>().toList();
    final cautions = herbs.expand((h) => h.safety).toList();
    final canMark = widget.sub != null && s.checkIn(widget.sub!, widget.day!, widget.slot!) == null;

    return AppPage(
      title: s.t('how_to_prepare'),
      actions: [SpeakButton(s.blendName(blend), s.lang, size: 44)],
      bottom: Row(children: [
        SizedBox(width: 56, child: Tooltip(message: 'Reset timer', child: SoftButton('', icon: Icons.replay_rounded, onTap: _reset, height: 54))),
        const SizedBox(width: 10),
        Expanded(
          child: _left == Duration.zero
              ? PrimaryButton(canMark ? s.t('mark_done') : 'Finish', icon: Icons.check_rounded, onTap: () {
                  if (canMark) {
                    s.mark(widget.sub!, widget.day!, widget.slot!, CheckStatus.done);
                    celebrate(context, message: 'Cup complete 🌿');
                  }
                  Navigator.pop(context);
                })
              : _running
                  ? PrimaryButton('Pause', icon: Icons.pause_rounded, color: C.ink, onTap: _pause)
                  : PrimaryButton(_left == null ? 'Start timer' : 'Resume', icon: Icons.play_arrow_rounded, onTap: () => _start(total)),
        ),
        if (canMark && _left != Duration.zero) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 56,
            child: SoftButton('', icon: Icons.done_all_rounded, color: C.mint, textColor: C.green, height: 54, onTap: () {
              s.mark(widget.sub!, widget.day!, widget.slot!, CheckStatus.done);
              celebrate(context, message: 'Cup complete 🌿');
              Navigator.pop(context);
            }),
          ),
        ],
      ]),
      children: [
        AppCard(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Photo(s.blendImage(blend), width: 62, height: 62, radius: 18, cacheWidth: 200),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (slot != null) Text('${s.t(slot.meal.periodKey).toUpperCase()} · DAY ${widget.day! + 1}', style: ts(11, w8, slot.meal.ink)),
                Text(s.blendName(blend), style: ts(15.5, w8)),
                Text(blend.grams.isEmpty ? '1 powder sachet' : '1 sachet · ${blend.grams}', style: ts(12, w5, C.muted)),
              ]),
            ),
          ]),
        ),
        if (slot != null) Padding(padding: const EdgeInsets.only(top: 10), child: NoteCard(s.timingText(blend, slot.meal), title: 'When to drink', color: slot.meal.tint, ink: slot.meal.ink, icon: Icons.restaurant_outlined)),
        if (slot == null) Padding(padding: const EdgeInsets.only(top: 10), child: NoteCard('${blend.foodLabel}, with about ${blend.gap} minutes between the cup and your meal.', title: 'When to drink', color: C.butter, ink: C.butterInk, icon: Icons.restaurant_outlined)),
        if (s.conflicts(blend)) const Padding(padding: EdgeInsets.only(top: 10), child: NoteCard('Your safety answers have changed since this box was planned. Do not take the affected cups until a qualified healthcare professional says it is safe. Reminders for them are off.', title: 'Check before your next cup', color: C.rose, ink: C.roseInk, icon: Icons.warning_amber_rounded)),
        const SizedBox(height: 6),
        Center(child: Steam(active: _running || _left == Duration.zero, height: 46)),
        Center(
          child: SizedBox(
            width: 240,
            height: 240,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: const Size(240, 240), painter: _Ticks(fraction)),
              Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, boxShadow: softShadow),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_left == Duration.zero ? 'READY' : (_running ? 'RESTING' : (_left == null ? 'REST TIME' : 'PAUSED')), style: ts(11, w8, C.muted)),
                  Text(clock, textScaler: TextScaler.noScaling, style: ts(44, w8)),
                  Text('of ${blend.restMinutes}:00 min', style: ts(11.5, w6, C.muted)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          _Spec(Icons.water_drop_outlined, '${blend.waterMl} ml', 'Water', C.sky, C.skyInk),
          const SizedBox(width: 8),
          const _Spec(Icons.thermostat_rounded, 'Hot', 'Temperature', C.peach, C.peachInk),
          const SizedBox(width: 8),
          _Spec(Icons.timer_outlined, '${blend.restMinutes} min', 'Rest', C.mint, C.green),
        ]),
        const SectionTitle('Steps'),
        for (var i = 0; i < steps.length; i++)
          AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            radius: 18,
            shadow: false,
            border: _step == i ? C.green : Colors.transparent,
            padding: const EdgeInsets.all(13),
            onTap: () => setState(() => _step = i),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(radius: 14, backgroundColor: i < _step ? C.green : C.mint, child: i < _step ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : Text('${i + 1}', style: ts(12.5, w8, C.green))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(steps[i].$1, style: ts(14, w8)), const SizedBox(height: 2), Text(steps[i].$2, style: ts(12.5, w5, C.muted, 1.45))])),
            ]),
          ),
        const SizedBox(height: 6),
        NoteCard(
          cautions.isEmpty ? 'Check with a qualified healthcare professional if you are pregnant, take medicines or have a health condition.' : cautions.take(4).map((c) => '• $c').join('\n'),
          title: 'Safety',
          color: C.rose,
          ink: C.roseInk,
          icon: Icons.health_and_safety_outlined,
        ),
      ],
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.value, this.label, this.bg, this.ink);
  final IconData icon;
  final String value, label;
  final Color bg, ink;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [Icon(icon, size: 20, color: ink), const SizedBox(height: 4), FittedBox(child: Text(value, style: ts(14.5, w8))), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w5, C.muted))]),
        ),
      );
}

class _Ticks extends CustomPainter {
  _Ticks(this.fraction);
  final double fraction;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 60; i++) {
      final a = i * pi / 30 - pi / 2;
      final big = i % 5 == 0;
      final outer = size.width / 2 - 2;
      final inner = outer - (big ? 18 : 11);
      canvas.drawLine(
        c + Offset(cos(a), sin(a)) * inner,
        c + Offset(cos(a), sin(a)) * outer,
        Paint()
          ..color = i < (fraction * 60).round() ? C.green : const Color(0xFFD5E0D9)
          ..strokeWidth = big ? 4 : 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Ticks old) => old.fraction != fraction;
}
