import 'package:flutter/material.dart';

import '../../domain/models/match_event.dart';

class MatchLastEvent extends StatelessWidget {
  const MatchLastEvent({required this.events, super.key});

  final List<MatchEvent> events;

  @override
  Widget build(BuildContext context) {
    final visible = events
        .where((event) => event.type != MatchEventType.halftime)
        .take(2)
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Row(
          children: [
            for (var index = 0; index < visible.length; index++) ...[
              if (index > 0) const SizedBox(width: 14),
              Flexible(child: Text(_label(visible[index]), maxLines: 1)),
            ],
          ],
        ),
      ),
    );
  }

  String _label(MatchEvent event) =>
      '${_icon(event.type)} ${event.minute}'
      '${event.extraMinute == null ? '' : '+${event.extraMinute}'}\' '
      '${event.player ?? event.team.name}';

  String _icon(MatchEventType type) => switch (type) {
    MatchEventType.goal ||
    MatchEventType.penalty ||
    MatchEventType.ownGoal => '⚽',
    MatchEventType.yellowCard => '🟨',
    MatchEventType.redCard => '🟥',
    MatchEventType.substitution => '🔄',
    MatchEventType.varReview => '📺',
    MatchEventType.halftime => '⏸',
    MatchEventType.fulltime => '🏁',
  };
}
