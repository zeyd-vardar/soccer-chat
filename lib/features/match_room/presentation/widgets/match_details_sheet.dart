import 'package:flutter/material.dart';

import '../../../matches/domain/models/football_match.dart';
import '../../domain/models/match_event.dart';

Future<void> showMatchDetailsSheet({
  required BuildContext context,
  required FootballMatch match,
  required List<MatchEvent> events,
  required bool isDemo,
  Widget? notificationSettings,
  Widget? demoControls,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .88,
    child: MatchDetailsSheet(
      match: match,
      events: events,
      isDemo: isDemo,
      notificationSettings: notificationSettings,
      demoControls: demoControls,
    ),
  ),
);

enum _DetailsPage { menu, lineups, fixtures, statistics, events }

class MatchDetailsSheet extends StatefulWidget {
  const MatchDetailsSheet({
    required this.match,
    required this.events,
    required this.isDemo,
    this.notificationSettings,
    this.demoControls,
    super.key,
  });

  final FootballMatch match;
  final List<MatchEvent> events;
  final bool isDemo;
  final Widget? notificationSettings;
  final Widget? demoControls;

  @override
  State<MatchDetailsSheet> createState() => _MatchDetailsSheetState();
}

class _MatchDetailsSheetState extends State<MatchDetailsSheet> {
  _DetailsPage _page = _DetailsPage.menu;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Row(
          children: [
            if (_page != _DetailsPage.menu)
              IconButton(
                tooltip: 'Maç detaylarına dön',
                onPressed: () => setState(() => _page = _DetailsPage.menu),
                icon: const Icon(Icons.arrow_back),
              )
            else
              const SizedBox(width: 48),
            Expanded(
              child: Text(
                _title,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: 'Maç menüsünü kapat',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      const Divider(height: 1),
      Expanded(child: _content()),
    ],
  );

  String get _title => switch (_page) {
    _DetailsPage.menu => 'Maç Detayları',
    _DetailsPage.lineups => 'Kadrolar',
    _DetailsPage.fixtures => 'Fikstür',
    _DetailsPage.statistics => 'İstatistikler',
    _DetailsPage.events => 'Maç Olayları',
  };

  Widget _content() => switch (_page) {
    _DetailsPage.menu => _menu(),
    _DetailsPage.lineups => LineupsView(
      match: widget.match,
      isDemo: widget.isDemo,
    ),
    _DetailsPage.fixtures => FixturesView(
      match: widget.match,
      isDemo: widget.isDemo,
    ),
    _DetailsPage.statistics => LiveStatisticsView(
      match: widget.match,
      events: widget.events,
      isDemo: widget.isDemo,
    ),
    _DetailsPage.events => _EventsView(events: widget.events),
  };

  Widget _menu() => ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [
      _MenuTile(
        icon: Icons.groups_outlined,
        title: 'Kadrolar',
        onTap: () => setState(() => _page = _DetailsPage.lineups),
      ),
      _MenuTile(
        icon: Icons.calendar_month_outlined,
        title: 'Fikstür',
        onTap: () => setState(() => _page = _DetailsPage.fixtures),
      ),
      _MenuTile(
        icon: Icons.query_stats,
        title: 'İstatistikler',
        onTap: () => setState(() => _page = _DetailsPage.statistics),
      ),
      _MenuTile(
        icon: Icons.format_list_bulleted,
        title: 'Tüm maç olayları',
        onTap: () => setState(() => _page = _DetailsPage.events),
      ),
      if (widget.notificationSettings != null) ...[
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: widget.notificationSettings!,
        ),
      ],
      if (widget.demoControls != null) ...[
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: widget.demoControls!,
        ),
      ],
    ],
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class LineupsView extends StatefulWidget {
  const LineupsView({required this.match, required this.isDemo, super.key});

  final FootballMatch match;
  final bool isDemo;

  @override
  State<LineupsView> createState() => _LineupsViewState();
}

class _LineupsViewState extends State<LineupsView> {
  var _homeSelected = true;

  @override
  Widget build(BuildContext context) {
    if (!widget.isDemo) {
      return const _EmptyDetailState(
        icon: Icons.groups_outlined,
        message: 'Kadro bilgisi henüz mevcut değil.',
      );
    }
    final players = _homeSelected ? _homePlayers : _awayPlayers;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                label: Text(widget.match.homeTeam.name),
              ),
              ButtonSegment(
                value: false,
                label: Text(widget.match.awayTeam.name),
              ),
            ],
            selected: {_homeSelected},
            onSelectionChanged: (value) =>
                setState(() => _homeSelected = value.first),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: players.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final player = players[index];
              return ListTile(
                dense: true,
                leading: CircleAvatar(child: Text(player.$1.toString())),
                title: Text(player.$2),
                subtitle: Text(player.$3),
              );
            },
          ),
        ),
      ],
    );
  }

  static const _homePlayers = [
    (1, 'Uğurcan Çakır', 'Kaleci'),
    (3, 'Joaquín Fernández', 'Defans'),
    (6, 'Batista Mendy', 'Orta saha'),
    (10, 'Enis Bardhi', 'Orta saha'),
    (94, 'Enis Destan', 'Forvet'),
  ];
  static const _awayPlayers = [
    (1, 'Fernando Muslera', 'Kaleci'),
    (6, 'Davinson Sánchez', 'Defans'),
    (23, 'Kaan Ayhan', 'Orta saha'),
    (53, 'Barış Alper Yılmaz', 'Kanat'),
    (9, 'Mauro Icardi', 'Forvet'),
  ];
}

class FixturesView extends StatelessWidget {
  const FixturesView({required this.match, required this.isDemo, super.key});

  final FootballMatch match;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final fixtures = isDemo
        ? [
            ('Geçmiş', '12 Ağustos', 'Kocaelispor', 'Trabzonspor', '0 - 2'),
            (
              'Bugün',
              'Bugün',
              match.homeTeam.name,
              match.awayTeam.name,
              '${match.homeScore} - ${match.awayScore}',
            ),
            ('Gelecek', '21 Ağustos', 'Trabzonspor', 'Başakşehir', '20:00'),
          ]
        : [
            (
              'Bugün',
              'Bugün',
              match.homeTeam.name,
              match.awayTeam.name,
              match.status == MatchStatus.scheduled
                  ? 'Planlandı'
                  : '${match.homeScore ?? 0} - ${match.awayScore ?? 0}',
            ),
          ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final fixture in fixtures) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(
              fixture.$1,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${fixture.$3}   ${fixture.$5}   ${fixture.$4}'),
            subtitle: Text(fixture.$2),
          ),
          const Divider(),
        ],
        if (!isDemo)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'Diğer takım fikstürleri mevcut football provider bu veriyi '
              'sağladığında burada gösterilir.',
            ),
          ),
      ],
    );
  }
}

class LiveStatisticsView extends StatelessWidget {
  const LiveStatisticsView({
    required this.match,
    required this.events,
    required this.isDemo,
    super.key,
  });

  final FootballMatch match;
  final List<MatchEvent> events;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    if (!isDemo) {
      return const _EmptyDetailState(
        icon: Icons.query_stats,
        message: 'Canlı istatistik bulunamadı.',
      );
    }
    final homeYellow = _eventCount(MatchEventType.yellowCard, true);
    final awayYellow = _eventCount(MatchEventType.yellowCard, false);
    final homeRed = _eventCount(MatchEventType.redCard, true);
    final awayRed = _eventCount(MatchEventType.redCard, false);
    final rows = <(String, String, String)>[
      ('54%', 'Topa sahip olma', '46%'),
      ('12', 'Toplam şut', '8'),
      ('6', 'İsabetli şut', '3'),
      ('5', 'Korner', '2'),
      ('9', 'Faul', '11'),
      ('$homeYellow', 'Sarı kart', '$awayYellow'),
      ('$homeRed', 'Kırmızı kart', '$awayRed'),
      ('86%', 'Pas isabeti', '82%'),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(match.homeTeam.name)),
            Expanded(
              child: Text(match.awayTeam.name, textAlign: TextAlign.end),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final row in rows)
          _StatRow(home: row.$1, label: row.$2, away: row.$3),
      ],
    );
  }

  int _eventCount(MatchEventType type, bool home) => events
      .where(
        (event) =>
            event.type == type &&
            event.team.id == (home ? match.homeTeam.id : match.awayTeam.id),
      )
      .length;
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.home, required this.label, required this.away});

  final String home;
  final String label;
  final String away;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        SizedBox(width: 54, child: Text(home, textAlign: TextAlign.center)),
        Expanded(child: Text(label, textAlign: TextAlign.center)),
        SizedBox(width: 54, child: Text(away, textAlign: TextAlign.center)),
      ],
    ),
  );
}

class _EventsView extends StatelessWidget {
  const _EventsView({required this.events});

  final List<MatchEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const _EmptyDetailState(
        icon: Icons.format_list_bulleted,
        message: 'Henüz gösterilecek maç olayı yok.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final event = events[index];
        return ListTile(
          dense: true,
          title: Text(event.player ?? _eventName(event.type)),
          subtitle: Text(event.team.name),
          trailing: Text(
            '${event.minute}${event.extraMinute == null ? '' : '+${event.extraMinute}'}\'',
          ),
        );
      },
    );
  }

  String _eventName(MatchEventType type) => switch (type) {
    MatchEventType.goal => 'Gol',
    MatchEventType.yellowCard => 'Sarı kart',
    MatchEventType.redCard => 'Kırmızı kart',
    MatchEventType.substitution => 'Oyuncu değişikliği',
    MatchEventType.varReview => 'VAR',
    MatchEventType.penalty => 'Penaltı',
    MatchEventType.ownGoal => 'Kendi kalesine gol',
    MatchEventType.halftime => 'İlk yarı sonucu',
    MatchEventType.fulltime => 'Maç sonucu',
  };
}

class _EmptyDetailState extends StatelessWidget {
  const _EmptyDetailState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
