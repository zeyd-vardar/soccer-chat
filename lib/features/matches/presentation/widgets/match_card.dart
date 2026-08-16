import 'package:flutter/material.dart';

import '../../domain/models/football_match.dart';
import '../../domain/models/team.dart';
import 'team_logo.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({
    required this.match,
    required this.onTap,
    this.isDemo = false,
    super.key,
  });

  final FootballMatch match;
  final VoidCallback onTap;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _Team(
                  team: match.homeTeam,
                  alignment: CrossAxisAlignment.start,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (match.isLive)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'LIVE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 6),
                    Text(
                      match.isLive || match.status == MatchStatus.finished
                          ? '${match.homeScore ?? 0}  -  ${match.awayScore ?? 0}'
                          : TimeOfDay.fromDateTime(
                              match.kickoffTime.toLocal(),
                            ).format(context),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (match.isLive)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            match.status == MatchStatus.halftime
                                ? 'Devre arası'
                                : '${match.minute ?? 0}\'',
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                          const SizedBox(width: 5),
                          const Icon(Icons.chat_bubble_outline, size: 14),
                        ],
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _Team(
                  team: match.awayTeam,
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team({required this.team, required this.alignment});

  final Team team;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: alignment,
    children: [
      TeamLogo(logoUrl: team.logoUrl, teamName: team.name),
      const SizedBox(height: 8),
      Text(
        team.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: alignment == CrossAxisAlignment.end
            ? TextAlign.end
            : TextAlign.start,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ],
  );
}
