import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme.dart';

final money = NumberFormat.currency(locale: 'en_GB', symbol: '£');
final dayFmt = DateFormat('EEE d MMM');
final longDayFmt = DateFormat('EEEE d MMMM');

String qtyText(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(q * 10 == (q * 10).roundToDouble() ? 1 : 2);

/// A big colourful card for the home screen.
class GradientCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String emoji;
  final Gradient gradient;
  final VoidCallback onTap;
  final String? badge;

  const GradientCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.gradient,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: gradient.colors.first.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(14)),
                      child: Text(emoji, style: const TextStyle(fontSize: 26)),
                    ),
                    const Spacer(),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Text(badge!, style: TextStyle(color: gradient.colors.last, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const Spacer(),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// - 3 + with a number you can type.
class QtyStepper extends StatelessWidget {
  final double qty;
  final ValueChanged<double> onChanged;
  final Color color;
  final bool compact;
  const QtyStepper({super.key, required this.qty, required this.onChanged, this.color = FwColors.purple, this.compact = false});

  Future<void> _type(BuildContext context) async {
    final c = TextEditingController(text: qty > 0 ? qtyText(qty) : '');
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quantity'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: 'e.g. 2 or 1.5'),
          onSubmitted: (t) => Navigator.pop(ctx, double.tryParse(t.replaceAll(',', '.'))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, double.tryParse(c.text.replaceAll(',', '.'))), child: const Text('OK')),
        ],
      ),
    );
    if (v != null && v >= 0) onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = compact ? 30.0 : 36.0;
    if (qty <= 0) {
      return SizedBox(
        height: s,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 14), minimumSize: Size(0, s)),
          onPressed: () => onChanged(1),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add'),
        ),
      );
    }
    return Container(
      height: s,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(s / 2)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove, () => onChanged(qty - 1 < 0 ? 0 : qty - 1), s),
          InkWell(
            onTap: () => _type(context),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: compact ? 28 : 34),
              child: Text(qtyText(qty), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: compact ? 15 : 17, color: color)),
            ),
          ),
          _btn(Icons.add, () => onChanged(qty + 1), s),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap, double s) => InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: s,
          height: s,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      );
}

/// Coloured status chip for an order.
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  static (String, Color, IconData) info(String s) {
    switch (s) {
      case 'EXPORTED':
        return ('Confirmed', FwColors.green, Icons.verified);
      case 'ACCEPTED':
        return ('Checked', FwColors.blue, Icons.fact_check);
      case 'CANCELLED':
        return ('Cancelled', FwColors.red, Icons.cancel);
      case 'FAILED':
        return ('Needs attention', FwColors.orange, Icons.warning_amber);
      case 'WAITING':
        return ('Waiting for signal', FwColors.amber, Icons.cloud_upload);
      case 'REFUSED':
        return ('Not sent', FwColors.red, Icons.error_outline);
      default:
        return ('Received', FwColors.purple, Icons.mark_email_read);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = info(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
    );
  }
}

/// Small text field dialog (comments).
Future<String?> askText(BuildContext context, {required String title, String initial = '', String hint = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, maxLines: 3, maxLength: 300, decoration: InputDecoration(hintText: hint)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
      ],
    ),
  );
}
