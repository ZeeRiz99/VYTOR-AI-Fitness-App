import 'package:vytor_ai/features/account/data/api_client.dart';

/// One coach answer, already checked by the server.
class CoachReply {
  const CoachReply({
    required this.conversationId,
    required this.reply,
    this.suggestions = const [],
    this.demo = false,
    this.fallback = false,
  });

  factory CoachReply.fromJson(Map<String, dynamic> j) => CoachReply(
    conversationId: j['conversation_id'] as String,
    reply: j['reply'] as String,
    suggestions: [
      for (final s in (j['suggestions'] as List? ?? const [])) '$s',
    ],
    demo: j['demo'] == true,
    fallback: j['fallback'] == true,
  );

  final String conversationId;
  final String reply;
  final List<String> suggestions;

  /// Server has no Gemini key: answers are labelled demo text.
  final bool demo;

  /// The model failed; this is the safe built-in answer.
  final bool fallback;
}

/// The coach endpoints the app uses. An interface so tests and screenshots
/// never touch the network.
abstract interface class CoachApi {
  Future<CoachReply> chat(String message, {String? conversationId});
}

class HttpCoachApi implements CoachApi {
  HttpCoachApi(this._client);

  final ApiClient _client;

  @override
  Future<CoachReply> chat(String message, {String? conversationId}) async {
    final body = await _client.post('/v1/ai/chat', {
      'message': message,
      'conversation_id': ?conversationId,
    });
    return CoachReply.fromJson(body);
  }
}
