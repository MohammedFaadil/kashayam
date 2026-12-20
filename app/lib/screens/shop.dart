import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/jute.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/files.dart';
import 'activate.dart';
import 'box_builder.dart';
import 'herbs.dart';
import 'onboarding.dart';
import 'profile.dart';
import 'sachet_reveal.dart';
import 'sachets.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/art.dart';
import '../core/progress.dart';
import 'progress_screen.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});
  @override
  State<PlansScreen> createState() => _PlansState();
}

class _PlansState extends State<PlansScreen> {
  late String _selected = AppScope.read(context).draftPlan.id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final cups = s.slots.length;
    final plan = s.plans.firstWhere((p) => p.id == _selected, orElse: () => s.plans.first);
    const tints = [C.peach, C.mint, C.butter, C.lavender];
    const inks = [C.peachInk, C.green, C.butterInk, C.lavenderInk];
    return AppPage(
      title: 'Choose a plan',
      bottom: Row(children: [
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Total', style: ts(11.5, w6, C.muted)), Text(rupees(plan.price(cups)), style: ts(22, w8))])),
        PrimaryButton('See my box', trailing: Icons.chevron_right_rounded, onTap: () {
          s.planDraft = plan.id;
          s.save();
          push(context, BoxPreviewScreen(planId: plan.id));
        }),
      ]),
      children: [
        const StepBar(step: 1, total: 4, labels: ['Plan', 'Box', 'Address', 'Payment']),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(12),
          radius: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('$cups cups a day', style: ts(14.5, w8)), Text(s.slots.map((c) => '${s.t(c.meal.key)} ${c.timeText}').join('\n'), style: ts(11.5, w5, C.muted, 1.5))])),
              TextButton(onPressed: () => push(context, const CupsScreen(setup: false)), child: Text('Change', style: ts(13, w8, C.green))),
            ]),
            const Divider(color: C.line),
            Row(children: [
              Expanded(child: Text('Focus: ${s.focus.map((f) => focusById(f).title).join(', ')}', style: ts(12.5, w6))),
              TextButton(onPressed: () => push(context, const FocusScreen(setup: false)), child: Text('Change', style: ts(13, w8, C.green))),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < s.plans.length; i++)
          () {
            final p = s.plans[i];
            final sel = p.id == _selected;
            final price = p.price(cups);
            return AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              radius: 22,
              color: sel ? const Color(0xFFF1F9F4) : C.card,
              border: sel ? C.green : Colors.transparent,
              padding: const EdgeInsets.all(13),
              onTap: () {
                s.planDraft = p.id;
                setState(() => _selected = p.id);
              },
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: tints[i % 4], borderRadius: BorderRadius.circular(17)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${p.days}', textScaler: TextScaler.noScaling, style: ts(18, w8, inks[i % 4], 1)), Text('days', textScaler: TextScaler.noScaling, style: ts(9.5, w7, inks[i % 4]))]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [Text(p.name, style: ts(15.5, w8)), if (p.id == 'monthly') const Pill('Popular', color: C.orange, textColor: Colors.white, size: 9.5)]),
                    // short lines that never wrap, so every plan card is the same height
                    Text('${p.sachets(cups)} sachets', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w8, C.ink)),
                    Text('${rupees((price / p.days).round())} a day', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w5, C.muted)),
                  ]),
                ),
                Text(rupees(price), style: ts(16, w8)),
                const SizedBox(width: 8),
                Icon(sel ? Icons.check_circle_rounded : Icons.circle_outlined, color: sel ? C.green : C.line),
              ]),
            );
          }(),
      ],
    );
  }
}

class WeekCard extends StatelessWidget {
  const WeekCard({super.key, required this.index, required this.week, required this.slots, required this.days, this.current = false, this.subtitle});
  final int index, days;
  final WeekPlan week;
  final List<CupSlot> slots;
  final bool current;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      radius: 22,
      border: current ? C.green : null,
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Week ${index + 1} · $days days${subtitle == null ? '' : ' · $subtitle'}', style: ts(13.5, w8))),
          if (current) const Pill('This week'),
          if (week.repeats) const Padding(padding: EdgeInsets.only(left: 6), child: Pill('Repeat', color: C.butter, textColor: C.butterInk)),
        ]),
        const SizedBox(height: 8),
        for (var c = 0; c < slots.length && c < week.blendIds.length; c++)
          () {
            final b = s.blend(week.blendIds[c]);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: slots[c].meal.tint,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: b == null ? null : () => push(context, BlendDetailScreen(blendId: b.id)),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(children: [
                      Photo(b == null ? '' : s.blendImage(b), width: 44, height: 44, radius: 12, cacheWidth: 140),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b == null ? 'Not chosen' : s.blendName(b), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13.5, w8)), Text('${s.timingText(b, slots[c].meal)} · ${slots[c].timeText}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w7, slots[c].meal.ink))])),
                      if (b != null) const Icon(Icons.chevron_right_rounded, size: 18, color: C.muted),
                    ]),
                  ),
                ),
              ),
            );
          }(),
      ]),
    );
  }
}

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key, this.planId});
  final String? planId; // null when only managing saved addresses
  @override
  State<AddressScreen> createState() => _AddressState();
}

class _AddressState extends State<AddressScreen> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final checkout = widget.planId != null;
    if (_sel >= s.addresses.length) _sel = 0;
    return AppPage(
      title: checkout ? 'Delivery address' : 'Saved addresses',
      bottom: checkout
          ? PrimaryButton('Deliver here', trailing: Icons.chevron_right_rounded, onTap: s.addresses.isEmpty ? null : () => push(context, PaymentScreen(planId: widget.planId!, address: s.addresses[_sel])))
          : PrimaryButton('Add address', icon: Icons.add_rounded, onTap: () => push(context, const AddressForm())),
      children: [
        if (checkout) ...[const StepBar(step: 3, total: 4, labels: ['Plan', 'Box', 'Address', 'Payment']), const SizedBox(height: 16)],
        for (var i = 0; i < s.addresses.length; i++)
          AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            radius: 20,
            border: checkout && _sel == i ? C.green : null,
            onTap: () => checkout ? setState(() => _sel = i) : push(context, AddressForm(index: i)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBox(s.addresses[i].label == 'Work' ? Icons.work_outline_rounded : Icons.home_outlined, color: C.mint, iconColor: C.green),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${s.addresses[i].label} · ${s.addresses[i].name}', style: ts(14, w8)), Text('${s.addresses[i].full}\n+91 ${s.addresses[i].phone}', style: ts(12.5, w5, C.muted, 1.5))])),
              IconButton(tooltip: 'Edit address', icon: const Icon(Icons.edit_outlined, size: 19), onPressed: () => push(context, AddressForm(index: i))),
            ]),
          ),
        if (s.addresses.isEmpty) const NoteCard('No saved address yet.', color: C.mint, ink: C.green),
        if (checkout) ...[
          const SizedBox(height: 4),
          SoftButton('Add a new address', icon: Icons.add_rounded, onTap: () => push(context, const AddressForm())),
          const SizedBox(height: 12),
          const NoteCard('Please check your PIN code and phone number so your box reaches you.'),
        ],
      ],
    );
  }
}

class AddressForm extends StatefulWidget {
  const AddressForm({super.key, this.index});
  final int? index;
  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  late final AppState _s = AppScope.read(context);
  late final Address? _old = widget.index == null ? null : _s.addresses[widget.index!];
  late String _label = _old?.label ?? 'Home';
  late final _name = TextEditingController(text: _old?.name ?? _s.profile.name);
  late final _phone = TextEditingController(text: _old?.phone ?? _s.profile.phone);
  late final _line = TextEditingController(text: _old?.line ?? '');
  late final _city = TextEditingController(text: _old?.city ?? '');
  late final _pin = TextEditingController(text: _old?.pin ?? _s.profile.pin);

  @override
  void dispose() {
    for (final c in [_name, _phone, _line, _city, _pin]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = _name.text.trim().isNotEmpty && _phone.text.length == 10 && _line.text.trim().length >= 5 && _city.text.trim().isNotEmpty && RegExp(r'^[1-9][0-9]{5}$').hasMatch(_pin.text);
    Widget field(TextEditingController c, String hint, {TextInputType? type, int? max, int lines = 1}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: c,
            keyboardType: type,
            minLines: lines,
            maxLines: lines,
            textCapitalization: TextCapitalization.words,
            inputFormatters: max == null ? null : [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(max)],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: hint),
          ),
        );
    return AppPage(
      title: _old == null ? 'New address' : 'Edit address',
      actions: [
        if (_old != null)
          IconBox(Icons.delete_outline_rounded, iconColor: C.roseInk, tooltip: 'Delete address', onTap: () async {
            if (await confirm(context, 'Delete address?', _old.full, yes: 'Delete', danger: true) && context.mounted) {
              _s.addresses.removeAt(widget.index!);
              _s.save();
              Navigator.pop(context);
            }
          }),
      ],
      bottom: PrimaryButton('Save address', onTap: ok
          ? () {
              final a = Address(label: _label, name: _name.text.trim(), phone: _phone.text, line: _line.text.trim(), city: _city.text.trim(), pin: _pin.text);
              if (_old == null) {
                _s.addresses.add(a);
              } else {
                _s.addresses[widget.index!] = a;
              }
              _s.save();
              Navigator.pop(context);
            }
          : null),
      children: [
        ChoiceChips<String>(options: const ['Home', 'Work', 'Other'], selected: (o) => _label == o, label: (o) => o, onTap: (o) => setState(() => _label = o)),
        const SizedBox(height: 16),
        field(_name, 'Full name'),
        field(_phone, 'Mobile number (10 digits)', type: TextInputType.phone, max: 10),
        field(_line, 'House, street and area', lines: 2),
        field(_city, 'City and state'),
        field(_pin, 'PIN code', type: TextInputType.number, max: 6),
      ],
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.planId, required this.address});
  final String planId;
  final Address address;
  @override
  State<PaymentScreen> createState() => _PaymentState();
}

class _PaymentState extends State<PaymentScreen> {
  String _method = 'UPI';
  bool _usePoints = false;
  bool _paying = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final plan = s.plans.firstWhere((p) => p.id == widget.planId);
    final price = plan.price(s.slots.length);
    final discount = _usePoints ? (s.points ~/ 3).clamp(0, price ~/ 10) : 0;
    final total = price - discount;
    final subtotal = total / 1.05;

    Future<void> pay() async {
      setState(() => _paying = true);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!context.mounted) return;
      final result = s.preview(plan.days);
      final sub = s.placeOrder(plan, widget.address, _method, result, discount: discount);
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => ConfirmationScreen(sub: sub)), (r) => r.isFirst);
    }

    Widget line(String k, String v, {bool bold = false, Color color = C.ink}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [Expanded(child: Text(k, style: ts(bold ? 15 : 13, bold ? w8 : w5, bold ? C.ink : C.muted))), Text(v, style: ts(bold ? 18 : 13.5, bold ? w8 : w7, color))]),
        );

    return AppPage(
      title: 'Order summary',
      bottom: PrimaryButton(_paying ? 'Placing your order…' : 'Place order · ${rupees(total)}', icon: Icons.lock_outline_rounded, onTap: _paying ? null : pay),
      children: [
        const StepBar(step: 4, total: 4, labels: ['Plan', 'Box', 'Address', 'Payment']),
        const SizedBox(height: 16),
        AppCard(
          child: Column(children: [
            Row(children: [
              const IconBox(Icons.inventory_2_outlined, color: C.mint, iconColor: C.green),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${plan.name} Kashayam box', style: ts(15, w8)), Text('${plan.days} days · ${plan.sachets(s.slots.length)} sachets', style: ts(12, w5, C.muted))])),
            ]),
            const Divider(height: 24, color: C.line),
            line('Box value before tax', '₹${subtotal.toStringAsFixed(2)}'),
            line('GST (5%, included)', '₹${(total - subtotal).toStringAsFixed(2)}'),
            if (discount > 0) line('Reward points discount', '− ${rupees(discount)}', color: C.green),
            line('Delivery', 'Free', color: C.green),
            const Divider(color: C.line),
            line('Total', rupees(total), bold: true),
          ]),
        ),
        const SizedBox(height: 10),
        AppCard(
          radius: 18,
          child: Row(children: [
            const Icon(Icons.stars_rounded, color: C.butterInk),
            const SizedBox(width: 10),
            Expanded(child: Text('Use reward points (${s.points} available)', style: ts(13, w7))),
            Switch(value: _usePoints, onChanged: s.points >= 3 ? (v) => setState(() => _usePoints = v) : null),
          ]),
        ),
        const SectionTitle('Deliver to'),
        AppCard(radius: 18, child: Text('${widget.address.name}\n${widget.address.full}', style: ts(13, w6, C.ink, 1.5))),
        const SectionTitle('Payment method'),
        for (final m in const [('UPI', Icons.qr_code_2_rounded), ('Card', Icons.credit_card_rounded), ('Net banking', Icons.account_balance_outlined), ('Wallet', Icons.account_balance_wallet_outlined)])
          AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            radius: 18,
            shadow: false,
            border: _method == m.$1 ? C.green : Colors.transparent,
            onTap: () => setState(() => _method = m.$1),
            child: Row(children: [Icon(m.$2, color: C.green), const SizedBox(width: 12), Expanded(child: Text(m.$1, style: ts(14, w7))), Icon(_method == m.$1 ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: _method == m.$1 ? C.green : C.muted)]),
          ),
        const NoteCard('No payment is collected in the app, and no card details are asked for.', color: C.mint, ink: C.green),
      ],
    );
  }
}

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.sub});
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FloatingLeaves(count: 10, opacity: .22, child: SafeArea(
        child: ListView(padding: const EdgeInsets.all(kPad), children: [
          const SizedBox(height: 24),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(width: 100, height: 100, decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white, size: 58)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Order placed!', textAlign: TextAlign.center, style: ts(26, w8)),
          const SizedBox(height: 4),
          Text('Order ${sub.id}', textAlign: TextAlign.center, style: ts(14, w7, C.muted)),
          const SizedBox(height: 8),
          if (sub.weeks.isNotEmpty)
            KashayamBox(
              sachets: [
                for (var c = 0; c < sub.cups; c++)
                  if (AppScope.of(context).blend(sub.weeks.first.blendIds[c]) case final b?) sachetFor(AppScope.of(context), b, sub.slots[c].meal, onTap: () => showSachetReveal(context, b.id, sub.slots[c].meal)),
              ],
              title: 'Your ${sub.planName} box',
              subtitle: '${sub.totalServings} powder sachets',
            ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(children: [
              _row('Plan', '${sub.planName} · ${sub.days} days'),
              _row('Sachets', '${sub.totalServings} (${sub.cups} a day)'),
              _row('Order value', rupees(sub.amount)),
              _row('Method', sub.payment),
              _row('Ordered on', fmtDate(sub.orderedOn)),
            ]),
          ),
          const SizedBox(height: 12),
          SoftButton('View receipt', icon: Icons.receipt_long_outlined, onTap: () => push(context, ReceiptScreen(sub: sub))),
          const SizedBox(height: 10),
          PrimaryButton('Track my order', icon: Icons.local_shipping_outlined, onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TrackingScreen(sub: sub)))),
          TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text('Back to home', style: ts(14, w7, C.muted))),
        ]),
      )),
    );
  }
}

Widget _row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [Expanded(child: Text(k, style: ts(13, w5, C.muted))), Flexible(child: Text(v, textAlign: TextAlign.right, style: ts(13.5, w8)))]),
    );

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.sub});
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final text = 'KASHAYAM ORDER SUMMARY (not a tax invoice)\nOrder: ${sub.id}\nDate: ${fmtDate(sub.orderedOn)}\nPlan: ${sub.planName}, ${sub.days} days, ${sub.totalServings} sachets\nOrder value (no payment collected): ${rupees(sub.amount)}\nDeliver to: ${sub.address.name}, ${sub.address.full}';
    return AppPage(
      title: 'Receipt',
      bottom: PrimaryButton('Copy receipt text', icon: Icons.copy_rounded, onTap: () {
        Clipboard.setData(ClipboardData(text: text));
        toast(context, 'Receipt copied');
      }),
      children: [
        ArtBanner(
          motif: 4,
          child: Row(children: [
            SizedBox(width: 108, height: 86, child: PlanBox(count: sub.cups, images: boxImages(s, sub))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Order summary', style: ts(17, w8)), Text(sub.id, style: ts(12.5, w7, C.muted)), const SizedBox(height: 6), Text(rupees(sub.amount), style: ts(24, w8, C.greenDark))])),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          radius: 26,
          child: Column(children: [
            _row('Ordered on', fmtDate(sub.orderedOn)),
            _row('Plan', '${sub.planName} · ${sub.days} days'),
            _row('Sachets', '${sub.totalServings} (${sub.cups} a day)'),
            _row('Method', sub.payment),
            const Divider(color: C.line),
            _row('Deliver to', sub.address.name),
            Align(alignment: Alignment.centerLeft, child: Text(sub.address.full, style: ts(12.5, w5, C.muted, 1.5))),
          ]),
        ),
        const SizedBox(height: 12),
        const NoteCard('This is an order summary, not a tax invoice. No payment was collected in the app.', color: C.butter, ink: C.butterInk),
      ],
    );
  }
}

/// Photos of the first week's sachets, for the little box drawings.
List<String> boxImages(AppState s, Subscription sub) => [
      if (sub.weeks.isNotEmpty)
        for (final id in sub.weeks.first.blendIds)
          if (s.blend(id) case final b?) s.blendImage(b)
    ];

/// How much of each week of a running box has been enjoyed.
List<double> weekParts(AppState s, Subscription sub) {
  final done = List<int>.filled((sub.days / 7).ceil(), 0);
  for (var day = 0; day < sub.days; day++) {
    for (var c = 0; c < sub.cups; c++) {
      if (s.checkIn(sub, day, c)?.status == CheckStatus.done) done[day ~/ 7]++;
    }
  }
  return [for (var w = 0; w < done.length; w++) done[w] / ((sub.days - w * 7).clamp(1, 7) * sub.cups)];
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(
      title: 'My boxes & orders',
      bottom: PrimaryButton('Buy another box', icon: Icons.add_shopping_cart_rounded, onTap: () => push(context, const PlansScreen())),
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          radius: 28,
          color: C.greenDark,
          onTap: () => push(context, const ScanScreen()),
          child: ArtBanner(
            motif: 6,
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3F9E75), C.greenDark]),
            child: Row(children: [
              const LeafBadge(Icons.qr_code_scanner_rounded, size: 54, ink: C.greenDark),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Activate a delivered box', style: ts(15.5, w8, Colors.white)), Text('Scan its QR code or type the code', style: ts(12, w6, Colors.white70))])),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        if (s.subs.isEmpty)
          const ArtBanner(
            tint: C.butter,
            motif: 3,
            padding: EdgeInsets.symmetric(vertical: 26, horizontal: 18),
            child: SizedBox(width: double.infinity, child: Column(children: [JutePouch(width: 120), SizedBox(height: 8), _EmptyOrders()])),
          ),
        for (var i = 0; i < s.subs.length; i++) _OrderCard(sub: s.subs[i], index: i),
      ],
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();
  @override
  Widget build(BuildContext context) => Column(children: [Text('No boxes yet', style: ts(17, w8)), const SizedBox(height: 4), Text('Your orders will appear here.', style: ts(13, w6, C.muted))]);
}

/// One order: its box, where it is, and what you can do next.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.sub, required this.index});
  final Subscription sub;
  final int index;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final done = sub.state == SubState.completed;
    final running = sub.startDate != null && !done;
    final delivered = sub.stage >= kOrderStages.length - 1;
    final (tint, ink) = done ? (C.lavender, C.lavenderInk) : (running ? (C.mint, C.green) : (C.peach, C.peachInk));
    final status = running ? 'Active' : (done ? 'Completed' : kOrderStages[sub.stage]);
    final parts = sub.startDate == null ? [for (var i = 0; i < kOrderStages.length; i++) i <= sub.stage ? 1.0 : 0.0] : weekParts(s, sub);

    final (String label, IconData icon, VoidCallback go) = running
        ? ('See progress', Icons.insights_rounded, () => push(context, const InsightsScreen()))
        : done
            ? ('Renew', Icons.autorenew_rounded, () => push(context, const PlansScreen()))
            : delivered
                ? ('Activate', Icons.qr_code_scanner_rounded, () => push(context, const ScanScreen()))
                : ('Track box', Icons.local_shipping_rounded, () => push(context, TrackingScreen(sub: sub)));

    Widget chip(IconData i, String t, VoidCallback f) => Expanded(
          child: Material(
            color: Colors.white.withValues(alpha: .85),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: f,
              child: SizedBox(height: 40, child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [Icon(i, size: 16, color: ink), const SizedBox(width: 5), Text(t, style: ts(12, w8))])))),
            ),
          ),
        );

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      radius: 30,
      color: tint,
      shadow: false,
      onTap: () => push(context, TrackingScreen(sub: sub)),
      child: ArtBanner(
        tint: tint,
        radius: 30,
        motif: index + 1,
        padding: const EdgeInsets.all(14),
        child: MediaQuery.withNoTextScaling(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              SizedBox(width: 112, height: 90, child: PlanBox(count: sub.cups, images: boxImages(s, sub), back: sub.days > 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(10)), child: Text(status, maxLines: 1, style: ts(10.5, w8, Colors.white))),
                  const SizedBox(height: 6),
                  Text('${sub.planName} · ${sub.days} days', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(16.5, w8)),
                  Text('${sub.totalServings} sachets · ${rupees(sub.amount)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, w6, C.muted)),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            SegmentBar(parts, color: ink, track: Colors.white),
            const SizedBox(height: 6),
            Text(sub.startDate == null ? '${sub.id} · ordered ${fmtDate(sub.orderedOn)}' : '${sub.id} · ${fmtDate(sub.startDate!)} to ${fmtDate(sub.endDate!)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w6, C.muted)),
            const SizedBox(height: 10),
            Row(children: [
              chip(icon, label, go),
              const SizedBox(width: 7),
              chip(Icons.receipt_long_rounded, 'Receipt', () => push(context, ReceiptScreen(sub: sub))),
              const SizedBox(width: 7),
              chip(Icons.report_gmailerrorred_rounded, 'Report', () => push(context, ReportIssueScreen(orderId: sub.id))),
            ]),
          ]),
        ),
      ),
    );
  }
}

const _stageLooks = [
  (Icons.shopping_bag_rounded, 'We have your order'),
  (Icons.verified_rounded, 'Your box is confirmed'),
  (Icons.inventory_2_rounded, 'Your sachets are packed'),
  (Icons.outbox_rounded, 'Your box has left us'),
  (Icons.local_shipping_rounded, 'Travelling to your city'),
  (Icons.delivery_dining_rounded, 'Arriving today'),
  (Icons.home_rounded, 'At your door'),
];

class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key, required this.sub});
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final delivered = sub.stage >= kOrderStages.length - 1;
    return AppPage(
      title: 'Track shipment',
      bottom: delivered
          ? (sub.startDate == null ? PrimaryButton('Activate this box', icon: Icons.qr_code_scanner_rounded, onTap: () => push(context, const ScanScreen())) : SoftButton('Report a problem', onTap: () => push(context, ReportIssueScreen(orderId: sub.id))))
          // Shipment updates come from the business. The team build has a button to move an order along.
          : (kShowAdmin ? PrimaryButton('Staff: next shipment stage', icon: Icons.fast_forward_rounded, color: C.ink, onTap: () => s.setOrderStage(sub, sub.stage + 1)) : SoftButton('Contact support', icon: Icons.support_agent_rounded, onTap: () => push(context, const HelpScreen()))),
      children: [
        ArtBanner(
          radius: 30,
          motif: 5,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF6EBD3), Color(0xFFEBD9B6)]),
          child: Row(children: [
            const JutePouch(width: 100),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Order ${sub.id}', style: ts(12, w8, const Color(0xFF8A6535))),
                const SizedBox(height: 4),
                Text(delivered ? 'Your box has arrived 🌿' : _stageLooks[sub.stage].$2, style: ts(18, w8, C.greenDark, 1.25)),
                const SizedBox(height: 8),
                SegmentBar([for (var i = 0; i < kOrderStages.length; i++) i <= sub.stage ? 1 : 0], track: Colors.white),
                const SizedBox(height: 5),
                Text('Step ${sub.stage + 1} of ${kOrderStages.length}', style: ts(11.5, w7, const Color(0xFF6E5430))),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        AppCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
          child: Column(children: [
            for (var i = 0; i < kOrderStages.length; i++)
              () {
                final reached = i <= sub.stage;
                final now = i == sub.stage;
                return IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Column(children: [
                      LeafBadge(reached ? (now ? _stageLooks[i].$1 : Icons.check_rounded) : _stageLooks[i].$1, size: 40, color: now ? C.green : (reached ? C.mint : C.bg), ink: now ? Colors.white : (reached ? C.green : const Color(0xFFA9BBB1))),
                      if (i < kOrderStages.length - 1) Expanded(child: Container(width: 3, constraints: const BoxConstraints(minHeight: 10), color: i < sub.stage ? C.green : C.line)),
                    ]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: now ? 12 : 0, vertical: now ? 9 : 4),
                          decoration: BoxDecoration(color: now ? C.mint : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(kOrderStages[i], style: ts(14, now ? w8 : w7, reached ? C.ink : C.muted)),
                            if (now) Text(_stageLooks[i].$2, style: ts(11.5, w6, C.muted)),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                );
              }(),
          ]),
        ),
        if (delivered && sub.startDate == null) ...[
          const SizedBox(height: 14),
          ArtBanner(
            motif: 0,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Activation code (normally printed on your box)', style: ts(12, w7, C.muted)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(sub.code, style: ts(24, w8, C.greenDark).copyWith(letterSpacing: 4)))),
                  IconBox(Icons.copy_rounded, tooltip: 'Copy code', color: C.mint, iconColor: C.green, onTap: () {
                    Clipboard.setData(ClipboardData(text: sub.code));
                    toast(context, 'Code copied');
                  }),
                ]),
              ),
            ]),
          ),
        ],
        // lets the team try the camera: show the label here and scan it with another phone
        if (kShowAdmin && sub.startDate == null) ...[
          const SizedBox(height: 10),
          SoftButton('Staff: show box QR label', icon: Icons.qr_code_2_rounded, color: C.butter, textColor: C.butterInk, onTap: () => showBoxLabel(context, sub)),
        ],
        const SizedBox(height: 12),
        MenuCard([
          MenuItem(Icons.report_gmailerrorred_rounded, 'Missing or damaged box?', () => push(context, ReportIssueScreen(orderId: sub.id)), subtitle: 'Send us a photo', tint: C.peach),
          MenuItem(Icons.support_agent_rounded, 'Contact support', () => push(context, const HelpScreen()), subtitle: 'Help and common questions', tint: C.sky),
        ]),
      ],
    );
  }
}

/// The QR label that goes on a box.
void showBoxLabel(BuildContext context, Subscription sub) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Box label · ${sub.id}', style: ts(18, w8)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.line, width: 1.5)),
              child: Column(children: [
                QrImageView(data: boxQrData(sub.code), size: 220, backgroundColor: Colors.white),
                Text(sub.code, style: ts(20, w8, C.greenDark).copyWith(letterSpacing: 4)),
              ]),
            ),
            const SizedBox(height: 10),
            Text('Open this on one screen and scan it from “Activate your box” on the phone that placed this order.', textAlign: TextAlign.center, style: ts(12.5, w6, C.muted, 1.45)),
          ]),
        ),
      ),
    );

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key, required this.orderId});
  final String orderId;
  @override
  State<ReportIssueScreen> createState() => _ReportIssueState();
}

class _ReportIssueState extends State<ReportIssueScreen> {
  String _cat = '';
  String _photo = '';
  final _detail = TextEditingController();

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1200, imageQuality: 75);
      if (x == null) return;
      final saved = await keepImage(x.path, 'issue');
      if (mounted) setState(() => _photo = saved);
    } catch (_) {
      if (mounted) toast(context, 'Could not add the photo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final mine = s.tickets.where((t) => t.orderId == widget.orderId).toList();
    return AppPage(
      title: 'Report a box issue',
      bottom: PrimaryButton('Submit report', onTap: _cat.isEmpty
          ? null
          : () {
              final id = 'TKT-${DateTime.now().millisecondsSinceEpoch % 100000}';
              s.tickets.insert(0, Ticket(id, widget.orderId, _cat, _detail.text.trim(), DateTime.now(), photo: _photo));
              s.addNote('order', 'Report $id saved', '$_cat for order ${widget.orderId}.');
              s.save();
              setState(() {
                _cat = '';
                _photo = '';
                _detail.clear();
              });
              toast(context, 'Report $id saved on this phone');
            }),
      children: [
        Text('Order ${widget.orderId}', style: ts(14, w7, C.muted)),
        const SectionTitle('What happened?'),
        ChoiceChips<String>(options: const ['Damaged outer box', 'Damaged sachets', 'Missing sachets', 'Box not received', 'Wrong item', 'Felt unwell after a cup'], selected: (o) => _cat == o, label: (o) => o, onTap: (o) => setState(() => _cat = o)),
        if (_cat == 'Felt unwell after a cup') const Padding(padding: EdgeInsets.only(top: 12), child: NoteCard('Stop using the product. If you have severe symptoms such as trouble breathing, swelling, fainting or chest pain, get emergency medical care now (India: 112).', title: 'Your health comes first', color: C.rose, ink: C.roseInk, icon: Icons.emergency_outlined)),
        const SizedBox(height: 14),
        TextField(controller: _detail, minLines: 3, maxLines: 5, decoration: const InputDecoration(hintText: 'Tell us more (optional)')),
        const SectionTitle('Photo (optional)'),
        Row(children: [
          if (_photo.isNotEmpty) Padding(padding: const EdgeInsets.only(right: 10), child: Photo(_photo, width: 80, height: 80)),
          IconBox(Icons.photo_camera_outlined, size: 56, tooltip: 'Take photo', onTap: () => _pick(ImageSource.camera)),
          const SizedBox(width: 10),
          IconBox(Icons.photo_library_outlined, size: 56, tooltip: 'Choose from gallery', onTap: () => _pick(ImageSource.gallery)),
        ]),
        if (mine.isNotEmpty) const SectionTitle('Your reports'),
        for (final t in mine)
          AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            radius: 18,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${t.id} · ${t.category}', style: ts(13.5, w8)), Text(fmtDate(t.at), style: ts(12, w5, C.muted))])),
              Pill(t.resolved ? 'Resolved' : 'Open', color: t.resolved ? C.mint : C.butter, textColor: t.resolved ? C.green : C.butterInk),
            ]),
          ),
      ],
    );
  }
}
