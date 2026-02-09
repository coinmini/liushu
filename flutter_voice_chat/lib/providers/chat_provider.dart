import 'package:flutter/material.dart';
import '../models/message.dart';
import '../services/api_service.dart';

class ChatProvider extends ChangeNotifier {
  final ApiService _api;
  final List<ChatMessage> _messages = [];
  bool _isSending = false;

  ChatProvider(this._api);

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;

  Future<void> loadHistory() async {
    try {
      final history = await _api.getHistory();
      _messages.clear();
      // 历史记录是倒序的，翻转为正序
      _messages.addAll(history.reversed);
      notifyListeners();
    } catch (e) {
      debugPrint('加载历史失败: $e');
    }
  }

  Future<void> sendVoice(String audioPath) async {
    _isSending = true;

    // 先显示用户消息（语音识别中）
    final userMsg = ChatMessage(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      userText: '语音识别中...',
    );
    _messages.add(userMsg);
    // AI 正在思考的 loading 消息
    final loadingMsg = ChatMessage(id: 'loading', isLoading: true);
    _messages.add(loadingMsg);
    notifyListeners();

    try {
      final result = await _api.sendVoice(audioPath);
      // 移除 loading 和临时用户消息，替换为完整结果
      _messages.removeWhere((m) => m.id == userMsg.id || m.id == 'loading');
      _messages.add(result);
    } catch (e) {
      _messages.removeWhere((m) => m.id == userMsg.id || m.id == 'loading');
      _messages.add(ChatMessage(
        id: 'error_${DateTime.now().millisecondsSinceEpoch}',
        userText: '发送失败',
        answerText: e.toString().replaceFirst('Exception: ', ''),
      ));
    }

    _isSending = false;
    notifyListeners();
  }

  Future<void> sendText(String text) async {
    _isSending = true;

    // 立刻显示用户消息
    final userMsg = ChatMessage(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      userText: text,
    );
    _messages.add(userMsg);
    // AI 正在思考的 loading 消息
    final loadingMsg = ChatMessage(id: 'loading', isLoading: true);
    _messages.add(loadingMsg);
    notifyListeners();

    try {
      final result = await _api.sendText(text);
      // 移除临时用户消息和 loading，替换为完整结果
      _messages.removeWhere((m) => m.id == userMsg.id || m.id == 'loading');
      _messages.add(result);
    } catch (e) {
      _messages.removeWhere((m) => m.id == userMsg.id || m.id == 'loading');
      _messages.add(ChatMessage(
        id: 'error_${DateTime.now().millisecondsSinceEpoch}',
        userText: text,
        answerText: e.toString().replaceFirst('Exception: ', ''),
      ));
    }

    _isSending = false;
    notifyListeners();
  }

  void clear() {
    _messages.clear();
    notifyListeners();
  }
}
