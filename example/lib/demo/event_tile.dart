import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'models.dart';

String formatRange(DayEvent event, {Duration fallback = const Duration(minutes: 30)}) {
  final format = DateFormat.jm();
  final end = event.end;
  if (end == null) return '${format.format(event.start)} · open-ended';
  final crossesMidnight = end.day != event.start.day;
  return '${crossesMidnight ? DateFormat('E ').add_jm().format(event.start) : format.format(event.start)} – ${format.format(end)}';
}

/// One event tile. Adapts to the box the package hands it: full layout when
/// tall, a single line when the slot is short.
class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, required this.constraints, this.onTap, this.dense = false, this.badge});

  final DayEvent<Meeting> event;
  final BoxConstraints constraints;
  final VoidCallback? onTap;

  /// Use the compact one-line layout regardless of height.
  final bool dense;

  /// Small text shown in the corner (e.g. the multi-column column index).
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final meeting = event.value;
    final kind = meeting.kind;
    final ink = kind.ink(brightness);
    final height = constraints.maxHeight.isFinite ? constraints.maxHeight : 64.0;
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth : double.infinity;
    final compact = dense || height < 40;
    final openEnded = event.end == null;

    final title = Text(
      meeting.title,
      maxLines: compact ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: compact ? 11 : 12.5, height: 1.15),
    );

    return SizedBox(
      width: width,
      height: height,
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: Material(
          color: kind.fill(brightness),
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                border: BorderDirectional(start: BorderSide(color: kind.color, width: 3)),
              ),
              padding: EdgeInsetsDirectional.fromSTEB(7, compact ? 2 : 6, 6, 2),
              child: compact
                  ? Row(
                      children: [
                        Expanded(child: title),
                        if (openEnded && width > 48) Icon(Icons.all_inclusive_rounded, size: 12, color: ink),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: title),
                            if (badge != null) Text(badge!, style: TextStyle(fontSize: 9, color: ink.withValues(alpha: .7), fontWeight: FontWeight.w600)),
                          ],
                        ),
                        if (height >= 54) ...[
                          const SizedBox(height: 3),
                          Text(
                            formatRange(event),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: ink.withValues(alpha: .8), fontSize: 10.5, fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                        ],
                        if (height >= 78 && meeting.location != null) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.place_outlined, size: 11, color: ink.withValues(alpha: .7)),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(meeting.location!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: ink.withValues(alpha: .7), fontSize: 10.5)),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet with an event's details.
Future<void> showEventDetails(BuildContext context, DayEvent<Meeting> event, {String? category, VoidCallback? onDelete}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final kind = event.value.kind;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: kind.fill(theme.brightness), child: Icon(kind.icon, color: kind.color)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(event.value.title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                ],
              ),
              const SizedBox(height: 16),
              _DetailRow(icon: Icons.schedule_rounded, text: formatRange(event)),
              if (event.value.location != null) _DetailRow(icon: Icons.place_outlined, text: event.value.location!),
              if (category != null) _DetailRow(icon: Icons.meeting_room_outlined, text: category),
              _DetailRow(icon: Icons.label_outline_rounded, text: kind.label),
              if (event.end == null) const _DetailRow(icon: Icons.info_outline_rounded, text: 'No end time: drawn with config.defaultEventDuration'),
              if (onDelete != null) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(context);
                    onDelete();
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete event'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: scheme.onSurface))),
        ],
      ),
    );
  }
}

/// Legend shown through `DayViewDecoration.header`.
class KindLegend extends StatelessWidget {
  const KindLegend({super.key, required this.count, this.label = 'events'});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: .5)))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Text('$count $label', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            for (final kind in MeetingKind.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: kind.color, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(kind.label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
