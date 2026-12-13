import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme.dart';
import 'common.dart';

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Opens a calendar where only the days the supplier delivers can be picked (from Settings > Mobile App:
/// cut-off time, no-delivery days, days ahead). The chosen day is used when the order is sent.
Future<void> pickDelivery(BuildContext context) async {
  final st = context.read<AppState>();
  final dates = st.me?.deliveryDates ?? const <DateTime>[];
  if (dates.isEmpty) {
    st.toast('Delivery days are not loaded yet. Pull down on the home screen to refresh.');
    return;
  }
  final current = st.cartDelivery != null && dates.any((d) => _sameDay(d, st.cartDelivery!)) ? st.cartDelivery! : dates.first;
  final picked = await showDatePicker(
    context: context,
    initialDate: current,
    firstDate: dates.first,
    lastDate: dates.last,
    selectableDayPredicate: (d) => dates.any((x) => _sameDay(x, d)),
    helpText: 'Choose the delivery day',
    confirmText: 'Use this day',
  );
  if (picked != null) st.setDelivery(picked);
}

/// "Delivery: Sat 5 Dec" chip; tap to change the day. Shown on Browse, Quick chat and the basket.
class DeliveryChip extends StatelessWidget {
  final bool light; // white text on a coloured bar
  const DeliveryChip({super.key, this.light = false});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final d = st.cartDelivery;
    final fg = light ? Colors.white : FwColors.deep;
    return Material(
      color: light ? Colors.white.withValues(alpha: 0.2) : FwColors.soft,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => pickDelivery(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.local_shipping_outlined, size: 17, color: fg),
            const SizedBox(width: 6),
            Text(d == null ? 'Choose delivery day' : 'Delivery: ${dayFmt.format(d)}',
                style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            Icon(Icons.edit_calendar, size: 16, color: fg),
          ]),
        ),
      ),
    );
  }
}
