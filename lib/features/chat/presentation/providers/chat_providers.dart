import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_chat_repository.dart';
import '../../data/repositories/unavailable_chat_repository.dart';
import '../../domain/repositories/chat_repository.dart';
import '../controllers/chat_controller.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (!AppConfig.isSupabaseConfigured) return UnavailableChatRepository();
  return SupabaseChatRepository(Supabase.instance.client);
});

final chatControllerProvider = ChangeNotifierProvider.autoDispose
    .family<ChatController, String>((ref, matchId) {
      final controller = ChatController(
        matchId,
        ref.watch(chatRepositoryProvider),
        ref.watch(authStateProvider.select((state) => state.value)),
      );
      controller.initialize();
      return controller;
    });
