import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../theme/app_theme.dart';
import '../widgets/message_bubble.dart';
import '../widgets/voice_record_button.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scrollCtrl = ScrollController();
  final _textCtrl = TextEditingController();
  bool _isVoiceMode = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().loadHistory();
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _sendText() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();
    context.read<ChatProvider>().sendText(text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final chat = context.watch<ChatProvider>();

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 44,
        title: const Text('AI 语音助手'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(
            height: 0.5,
            color: const Color(0xFFD9D9D9),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, size: 24),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (_) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.logout),
                        title: const Text('退出登录'),
                        onTap: () {
                          Navigator.pop(context);
                          auth.logout();
                          chat.clear();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 消息列表
          Expanded(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Container(
                color: AppColors.chatBg,
                child: chat.messages.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        itemCount: chat.messages.length,
                        itemBuilder: (_, i) =>
                            MessageBubble(message: chat.messages[i]),
                      ),
              ),
            ),
          ),

          // 底部输入栏（微信风格）
          _buildInputBar(chat),
        ],
      ),
    );
  }

  Widget _buildInputBar(ChatProvider chat) {
    final enabled = !chat.isSending;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.inputBarBg,
        border: Border(
          top: BorderSide(color: AppColors.inputBorder, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 语音/键盘切换按钮
              GestureDetector(
                onTap: () {
                  setState(() => _isVoiceMode = !_isVoiceMode);
                  if (_isVoiceMode) {
                    FocusScope.of(context).unfocus();
                  }
                },
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  child: Icon(
                    _isVoiceMode ? Icons.keyboard_alt_outlined : Icons.mic_none,
                    color: const Color(0xFF333333),
                    size: 28,
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // 中间区域：按住说话 或 文字输入框
              Expanded(
                child: _isVoiceMode
                    ? VoiceRecordButton(
                        enabled: enabled,
                        onRecorded: (path) {
                          chat.sendVoice(path);
                        },
                      )
                    : Container(
                        constraints: const BoxConstraints(maxHeight: 100),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.inputBorder,
                            width: 0.5,
                          ),
                        ),
                        child: TextField(
                          controller: _textCtrl,
                          maxLines: null,
                          enabled: enabled,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendText(),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF333333),
                          ),
                          decoration: const InputDecoration(
                            hintText: '输入消息...',
                            hintStyle: TextStyle(color: AppColors.hintText),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            filled: false,
                          ),
                        ),
                      ),
              ),

              const SizedBox(width: 4),

              // 发送按钮（文字模式时显示）/ 空占位（语音模式）
              if (!_isVoiceMode)
                GestureDetector(
                  onTap: enabled ? _sendText : null,
                  child: Container(
                    width: 56,
                    height: 38,
                    decoration: BoxDecoration(
                      color: enabled ? AppColors.teal : AppColors.inputBorder,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '发送',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.mic_none_rounded,
            size: 56,
            color: AppColors.hintText.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            '按住下方按钮开始对话',
            style: TextStyle(
              color: AppColors.hintText,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
