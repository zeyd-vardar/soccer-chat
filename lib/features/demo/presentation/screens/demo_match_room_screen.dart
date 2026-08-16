import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../match_room/domain/models/match_event.dart';
import '../../../match_room/presentation/widgets/match_details_sheet.dart';
import '../../../match_room/presentation/widgets/match_last_event.dart';
import '../../../match_room/presentation/widgets/match_score_header.dart';
import '../../application/demo_match_engine.dart';
import '../providers/demo_providers.dart';
import '../widgets/demo_chat_panel.dart';

class DemoMatchRoomScreen extends ConsumerStatefulWidget {
  const DemoMatchRoomScreen({required this.matchId, super.key});

  final String matchId;

  @override
  ConsumerState<DemoMatchRoomScreen> createState() =>
      _DemoMatchRoomScreenState();
}

class _DemoMatchRoomScreenState extends ConsumerState<DemoMatchRoomScreen> {
  DemoMatchEngine? _engine;
  String? _handledEventId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final engine = ref.read(demoMatchEngineProvider(widget.matchId));
      engine.addListener(_onDemoEvent);
      _engine = engine;
    });
  }

  void _onDemoEvent() {
    if (!mounted || _engine == null) return;
    final eventId = _engine!.latestEventId;
    if (eventId == null || eventId == _handledEventId) return;
    _handledEventId = eventId;
    final event = _engine!.details.events.firstWhere(
      (item) => item.id == eventId,
    );
    final enabled = ref.read(demoNotificationTypesProvider);
    if (!enabled.contains(event.type.name) || !_isPreviewable(event.type)) {
      return;
    }
    final match = _engine!.details.match;
    ScaffoldMessenger.of(context)
      ..hideCurrentMaterialBanner()
      ..showMaterialBanner(
        MaterialBanner(
          leading: Text(
            _eventIcon(event.type),
            style: const TextStyle(fontSize: 24),
          ),
          content: Text(
            '${_eventTitle(event.type)}\n'
            '${match.homeTeam.name} ${match.homeScore} - ${match.awayScore} '
            '${match.awayTeam.name}\n${event.minute}\' ${event.player ?? ''}',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
              child: const Text('Kapat'),
            ),
          ],
        ),
      );
  }

  bool _isPreviewable(MatchEventType type) => const {
    MatchEventType.goal,
    MatchEventType.yellowCard,
    MatchEventType.redCard,
    MatchEventType.substitution,
  }.contains(type);

  @override
  void dispose() {
    _engine?.removeListener(_onDemoEvent);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(demoMatchEngineProvider(widget.matchId));
    final details = engine.details;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          MatchScoreHeader(
            match: details.match,
            isDemo: false,
            onMenuPressed: () => showMatchDetailsSheet(
              context: context,
              match: details.match,
              events: details.events,
              isDemo: true,
            ),
          ),
          MatchLastEvent(events: details.events),
          const Expanded(child: DemoChatPanel()),
        ],
      ),
    );
  }
}

String _eventTitle(MatchEventType type) => switch (type) {
  MatchEventType.goal => 'GOL!',
  MatchEventType.yellowCard => 'Sarı kart',
  MatchEventType.redCard => 'Kırmızı kart',
  MatchEventType.substitution => 'Oyuncu değişikliği',
  _ => 'Maç olayı',
};

String _eventIcon(MatchEventType type) => switch (type) {
  MatchEventType.goal => '⚽',
  MatchEventType.yellowCard => '🟨',
  MatchEventType.redCard => '🟥',
  MatchEventType.substitution => '🔄',
  _ => '⚽',
};
