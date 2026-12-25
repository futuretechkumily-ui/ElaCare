import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';

/// A chat laid out like WhatsApp: the newest message at the bottom, the
/// screen opens at the newest, a date line between days, my messages on the
/// right in green. [items] are oldest first. [header] (case details, buttons)
/// sits above the first message.
class ChatView<T> extends StatelessWidget {
  const ChatView({
    super.key,
    required this.items,
    required this.at,
    required this.mine,
    required this.content,
    this.keyOf,
    this.header,
    this.empty,
    this.controller,
    this.padding = const EdgeInsets.fromLTRB(10, 8, 10, 8),
  });

  final List<T> items;
  final DateTime Function(T) at;
  final bool Function(T) mine;
  final Widget Function(BuildContext context, T item) content;
  final Key? Function(T)? keyOf;
  final Widget? header;
  final Widget? empty;
  final ScrollController? controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final newest = items.reversed.toList();
    return CustomScrollView(
      reverse: true,
      controller: controller,
      slivers: [
        SliverPadding(
          padding: padding,
          sliver: SliverList.builder(
            itemCount: newest.length,
            itemBuilder: (context, i) {
              final m = newest[i];
              final older = i + 1 < newest.length ? newest[i + 1] : null;
              final day = at(m);
              final newDay = older == null || !_sameDay(at(older), day);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (newDay) ChatDayLine(day: day),
                  ChatBubble(
                    key: keyOf?.call(m),
                    mine: mine(m),
                    time: day,
                    child: content(context, m),
                  ),
                ],
              );
            },
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?header,
                if (items.isEmpty && empty != null)
                  Padding(padding: const EdgeInsets.all(24), child: empty),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today", "Yesterday" or "25 December 2026" between days.
class ChatDayLine extends StatelessWidget {
  const ChatDayLine({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.clock();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(day.year, day.month, day.day);
    final gap = today.difference(d).inDays;
    final text = gap == 0
        ? app.t('today')
        : gap == 1
        ? app.t('chat.yesterday')
        : '${d.day} ${app.t('month.${d.month}')}'
              '${d.year == today.year ? '' : ' ${d.year}'}';
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF233138) : const Color(0xFFE4EAE6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: dark ? const Color(0xFFD1D7DB) : const Color(0xFF4A5A50),
          ),
        ),
      ),
    );
  }
}

/// One message: mine on the right in green, theirs on the left; the time at
/// the bottom right.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.mine,
    required this.time,
    required this.child,
  });
  final bool mine;
  final DateTime time;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = mine
        ? (dark ? const Color(0xFF005C4B) : const Color(0xFFDCF8C6))
        : (dark ? const Color(0xFF202C33) : Colors.white);
    final ink = dark ? const Color(0xFFE9EDEF) : const Color(0xFF111B21);
    final soft = dark ? const Color(0xFF9DB0A8) : const Color(0xFF667781);
    String two(int n) => n.toString().padLeft(2, '0');
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final clock = '$h:${two(time.minute)} ${time.hour < 12 ? 'AM' : 'PM'}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: EdgeInsets.only(
            top: 2,
            bottom: 2,
            left: mine ? 40 : 0,
            right: mine ? 0 : 40,
          ),
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: Radius.circular(mine ? 12 : 2),
              bottomRight: Radius.circular(mine ? 2 : 12),
            ),
            boxShadow: dark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 1,
                      offset: Offset(0, 1),
                    ),
                  ],
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: ink, fontSize: 15),
            child: IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  child,
                  const SizedBox(height: 2),
                  Text(
                    clock,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 11, color: soft),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
