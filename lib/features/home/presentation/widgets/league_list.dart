import 'package:flutter/material.dart';

import '../../../matches/domain/models/league.dart';

class LeagueList extends StatelessWidget {
  const LeagueList({
    required this.leagues,
    required this.onLeagueTap,
    super.key,
  });

  final List<League> leagues;
  final ValueChanged<League> onLeagueTap;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: EdgeInsets.zero,
    itemCount: leagues.length,
    separatorBuilder: (_, _) => const Divider(height: 1, indent: 64),
    itemBuilder: (context, index) {
      final league = leagues[index];
      return LeagueListItem(league: league, onTap: () => onLeagueTap(league));
    },
  );
}

class LeagueListItem extends StatelessWidget {
  const LeagueListItem({required this.league, required this.onTap, super.key});

  final League league;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 64,
    leading: CircleAvatar(
      radius: 19,
      backgroundImage: league.logoUrl.isEmpty
          ? null
          : NetworkImage(league.logoUrl),
      child: league.logoUrl.isEmpty
          ? const Icon(Icons.emoji_events_outlined)
          : null,
    ),
    title: Text(
      league.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      league.country,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
