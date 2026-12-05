import 'package:flutter/foundation.dart';
import '../services/ai_chat_service.dart';

class ChatMessage {
  final bool isUser;
  final String text;

  const ChatMessage({required this.isUser, required this.text});
}

class ChatProvider extends ChangeNotifier {
  final List<ChatMessage> _messages = [];
  int _remainingQuota = 0;
  int _quotaLimit = 30;
  bool _quotaLoaded = false;
  bool _isLoadingHistory = false;
  bool _isSending = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  int get remainingQuota => _remainingQuota;
  int get quotaLimit => _quotaLimit;
  bool get quotaLoaded => _quotaLoaded;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isSending => _isSending;
  bool get isQuotaExhausted => _quotaLoaded && _remainingQuota <= 0;

  /// Ambil kuota dan riwayat persisten saat halaman dibuka.
  String _cleanAssistantText(String text) {
    return text.replaceAll('**', '').replaceAll('__', '').trim();
  }

  Future<void> initialize() async {
    await Future.wait<void>([loadQuota(), loadHistory()]);
  }

  /// Ambil sisa kuota dari server saat halaman dibuka.
  Future<void> loadQuota() async {
    try {
      final quota = await AiChatService.fetchQuota();
      _remainingQuota = quota.remaining;
      _quotaLimit = quota.limit;
      _quotaLoaded = true;
    } on AiChatException catch (_) {
      // Jangan menganggap kegagalan jaringan sebagai kuota habis.
      _quotaLoaded = false;
    } catch (_) {
      _quotaLoaded = false;
    }
    notifyListeners();
  }

  Future<void> loadHistory() async {
    _isLoadingHistory = true;
    notifyListeners();
    try {
      final history = await AiChatService.fetchHistory();
      _messages
        ..clear()
        ..addAll(
          history.map(
            (message) => ChatMessage(
              isUser: message.isUser,
              text: message.isUser
                  ? message.text
                  : _cleanAssistantText(message.text),
            ),
          ),
        );
    } on AiChatException catch (error) {
      _messages
        ..clear()
        ..add(ChatMessage(isUser: false, text: error.message));
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<void> deleteHistory() async {
    if (_isSending) return;
    await AiChatService.deleteHistory();
    _messages.clear();
    notifyListeners();
  }

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending || _isLoadingHistory || isQuotaExhausted) {
      return;
    }

    _messages.add(ChatMessage(isUser: true, text: trimmed));
    _isSending = true;
    notifyListeners();

    try {
      final reply = await AiChatService.sendMessage(
        _messages.map((m) => (isUser: m.isUser, text: m.text)).toList(),
      );
      _messages.add(
        ChatMessage(
          isUser: false,
          text: _cleanAssistantText(reply.text),
        ),
      );
      if (reply.remaining != null) {
        _remainingQuota = reply.remaining!;
        _quotaLoaded = true;
      }
      if (reply.limit != null) _quotaLimit = reply.limit!;
    } on AiChatException catch (error) {
      if (error.isQuotaExhausted) {
        _remainingQuota = 0;
        _quotaLoaded = true;
      }
      _messages.add(ChatMessage(isUser: false, text: error.message));
    } catch (_) {
      _messages.add(
        const ChatMessage(
          isUser: false,
          text: 'Asisten sedang tidak bisa dihubungi. Coba lagi sebentar.',
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
