import 'package:market_space/core/network/api_client.dart';

class HomeLivingChatRepository {
  final ApiClient _apiClient;

  HomeLivingChatRepository(this._apiClient);

  /// Starts or retrieves a General Store or Context-Aware conversation for a Business.
  Future<Map<String, dynamic>> startContextualConversation({
    required String businessId,
    required String contextType,
    String? contextId,
  }) async {
    final response = await _apiClient.post(
      '/conversations/contextual',
      data: {
        'businessId': businessId,
        'contextType': contextType,
        if (contextId != null && contextId.trim().isNotEmpty)
          'contextId': contextId.trim(),
      },
    );
    final raw = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  /// Sends a text or structured commerce message inside a conversation.
  Future<Map<String, dynamic>> sendStructuredMessage({
    required String conversationId,
    required String text,
    String messageType = 'text',
    Map<String, dynamic>? payload,
    String? clientMessageId,
  }) async {
    final response = await _apiClient.post(
      '/conversations/$conversationId/messages',
      data: {
        'text': text,
        'messageType': messageType,
        'payload': ?payload,
        if (clientMessageId != null && clientMessageId.trim().isNotEmpty)
          'clientMessageId': clientMessageId.trim(),
      },
    );
    final raw = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }
}
