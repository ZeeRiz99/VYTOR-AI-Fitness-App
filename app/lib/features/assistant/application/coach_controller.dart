import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/assistant/data/coach_api.dart';

part 'coach_controller.g.dart';

/// The coach API for the signed-in account.
@riverpod
Future<CoachApi> coachApi(Ref ref) async => HttpCoachApi(
  await ref.read(accountControllerProvider.notifier).apiClient(),
);

class CoachMessage {
  const CoachMessage({
    required this.fromUser,
    required this.text,
    this.demo = false,
    this.fallback = false,
  });

  final bool fromUser;
  final String text;
  final bool demo;
  final bool fallback;
}

class CoachState {
  const CoachState({
    this.messages = const [],
    this.suggestions = const [],
    this.conversationId,
    this.sending = false,
    this.error,
  });

  final List<CoachMessage> messages;
  final List<String> suggestions;
  final String? conversationId;
  final bool sending;
  final String? error;

  CoachState copyWith({
    List<CoachMessage>? messages,
    List<String>? suggestions,
    String? conversationId,
    bool? sending,
    String? error,
    bool clearError = false,
  }) => CoachState(
    messages: messages ?? this.messages,
    suggestions: suggestions ?? this.suggestions,
    conversationId: conversationId ?? this.conversationId,
    sending: sending ?? this.sending,
    error: clearError ? null : (error ?? this.error),
  );
}

/// One chat thread for this app session. History lives on the server
/// (deleted with the account, included in the export).
@riverpod
class CoachController extends _$CoachController {
  @override
  CoachState build() => const CoachState();

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.sending) return;
    state = state.copyWith(
      messages: [
        ...state.messages,
        CoachMessage(fromUser: true, text: message),
      ],
      suggestions: const [],
      sending: true,
      clearError: true,
    );
    try {
      final reply = await _ask(message);
      state = state.copyWith(
        messages: [
          ...state.messages,
          CoachMessage(
            fromUser: false,
            text: reply.reply,
            demo: reply.demo,
            fallback: reply.fallback,
          ),
        ],
        suggestions: reply.suggestions,
        conversationId: reply.conversationId,
        sending: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(sending: false, error: _friendly(e));
    }
  }

  Future<CoachReply> _ask(String message) async {
    final api = await ref.read(coachApiProvider.future);
    try {
      return await api.chat(message, conversationId: state.conversationId);
    } on ApiException catch (e) {
      // Consent given on this phone but not yet synced: sync, then retry.
      if (e.code != 'consent_required') rethrow;
      await ref.read(accountControllerProvider.notifier).syncNow();
      return await api.chat(message, conversationId: state.conversationId);
    }
  }

  static String _friendly(ApiException e) => switch (e.code) {
    'offline' =>
      "You're offline. The coach needs internet; your plan "
          'and tracking still work.',
    'rate_limited' => "You've asked a lot this hour. Try again a bit later.",
    'consent_required' =>
      'Allow the coach to use your profile in Settings, then sync.',
    'ai_unavailable' => 'The coach is not available on this server yet.',
    _ => e.message,
  };
}
