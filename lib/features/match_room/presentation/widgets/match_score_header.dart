import 'package:flutter/material.dart';

import '../../../matches/domain/models/football_match.dart';
import '../../../matches/domain/models/team.dart';
import '../../../matches/presentation/widgets/team_logo.dart';

class MatchScoreHeader extends StatelessWidget {
  const MatchScoreHeader({
    required this.match,
    required this.onMenuPressed,
    this.isDemo = false,
    super.key,
  });

  final FootballMatch match;
  final VoidCallback onMenuPressed;
  final bool isDemo;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const BackButton(),
                const Spacer(),
                if (isDemo) const _DemoBadge(),
                IconButton(
                  tooltip: 'Maç menüsünü aç',
                  onPressed: onMenuPressed,
                  icon: const Icon(Icons.more_vert),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: _CompactTeam(team: match.homeTeam)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      Text(
                        '${match.homeScore ?? 0}  -  ${match.awayScore ?? 0}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _minuteLabel(context, match),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: match.isLive
                                ? Colors.redAccent
                                : Colors.grey,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _statusLabel(match),
                            style: TextStyle(
                              color: match.isLive ? Colors.redAccent : null,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: _CompactTeam(team: match.awayTeam)),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  String _minuteLabel(BuildContext context, FootballMatch match) =>
      switch (match.status) {
        MatchStatus.scheduled => TimeOfDay.fromDateTime(
          match.kickoffTime.toLocal(),
        ).format(context),
        MatchStatus.halftime => 'Devre arası',
        MatchStatus.finished => '${match.minute ?? 90}\'',
        _ => '${match.minute ?? 0}\'',
      };

  String _statusLabel(FootballMatch match) => switch (match.status) {
    MatchStatus.scheduled => 'PLANLANDI',
    MatchStatus.finished => 'MAÇ BİTTİ',
    MatchStatus.postponed => 'ERTELENDİ',
    MatchStatus.cancelled => 'İPTAL',
    _ => 'CANLI',
  };
}

class _CompactTeam extends StatelessWidget {
  const _CompactTeam({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TeamLogo(logoUrl: team.logoUrl, teamName: team.name, size: 38),
      const SizedBox(height: 5),
      Text(
        team.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Text(
      'DEMO',
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
    ),
  );
}
