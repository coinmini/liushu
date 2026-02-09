import 'package:flutter/material.dart';
import '../../models/message.dart';
import '../../theme/app_theme.dart';
import 'audio_player_bar.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    if (message.isLoading) {
      return _buildLoading();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          if (message.userText != null) _buildUserSection(),
          if (message.userText != null && message.answerText != null)
            const SizedBox(height: 24),
          if (message.answerText != null) _buildAiSection(),
        ],
      ),
    );
  }

  /// 用户消息区域：语音条（上）+ 文字转写（下）
  Widget _buildUserSection() {
    final hasAudio = message.userAudioUrl != null;

    return Padding(
      padding: const EdgeInsets.only(left: 60, right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 语音条气泡（如果有音频）
          if (hasAudio)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: _buildBubble(
                    isUser: true,
                    color: AppColors.userBubble,
                    child: AudioPlayerBar(
                      audioUrl: message.userAudioUrl!,
                      isUser: true,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _buildAvatar(isUser: true),
              ],
            ),

          // 文字转写（在语音条下方）
          if (message.userText != null) ...[
            if (hasAudio) const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: _buildBubble(
                    isUser: true,
                    color: AppColors.userBubble,
                    showTriangle: !hasAudio,
                    child: Text(
                      message.userText!,
                      style: const TextStyle(
                        color: AppColors.userText,
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // 头像占位（和语音条对齐）
                hasAudio
                    ? const SizedBox(width: 40)
                    : _buildAvatar(isUser: true),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// AI 消息区域：语音条（上）+ 文字内容（下）
  Widget _buildAiSection() {
    final hasAudio = message.answerAudioUrl != null;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 语音条气泡（如果有音频）
          if (hasAudio)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAvatar(isUser: false),
                const SizedBox(width: 4),
                Flexible(
                  child: _buildBubble(
                    isUser: false,
                    color: AppColors.aiBubble,
                    child: AudioPlayerBar(
                      audioUrl: message.answerAudioUrl!,
                      isUser: false,
                    ),
                  ),
                ),
              ],
            ),

          // 文字内容（在语音条下方）
          if (message.answerText != null) ...[
            if (hasAudio) const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                hasAudio
                    ? const SizedBox(width: 40)
                    : _buildAvatar(isUser: false),
                const SizedBox(width: 4),
                Flexible(
                  child: _buildBubble(
                    isUser: false,
                    color: AppColors.aiBubble,
                    showTriangle: !hasAudio,
                    child: Text(
                      message.answerText!,
                      style: const TextStyle(
                        color: AppColors.aiText,
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 通用气泡容器
  Widget _buildBubble({
    required bool isUser,
    required Color color,
    required Widget child,
    bool showTriangle = true,
  }) {
    return CustomPaint(
      painter: showTriangle
          ? _BubbleTrianglePainter(color: color, isUser: isUser)
          : null,
      child: Container(
        margin: EdgeInsets.only(
          left: isUser ? 0 : 6,
          right: isUser ? 6 : 0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        child: child,
      ),
    );
  }

  Widget _buildAvatar({required bool isUser}) {
    if (isUser) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: AppColors.teal,
        ),
        child: const Icon(Icons.person, color: Colors.white, size: 22),
      );
    }
    // AI 头像：点击可放大查看
    return Builder(
      builder: (context) => GestureDetector(
        onTap: () => _showAvatarFullScreen(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.asset(
            'assets/images/ai_avatar.png',
            width: 40,
            height: 40,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  void _showAvatarFullScreen(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        barrierDismissible: true,
        pageBuilder: (_, __, ___) => GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/ai_avatar_large.png',
                width: 260,
                height: 260,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 60, top: 4, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatar(isUser: false),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.aiBubble,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.hintText,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '正在思考...',
                  style: TextStyle(color: AppColors.hintText, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 绘制微信气泡的小三角尖角
class _BubbleTrianglePainter extends CustomPainter {
  final Color color;
  final bool isUser;

  _BubbleTrianglePainter({required this.color, required this.isUser});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    const triangleWidth = 6.0;
    const triangleHeight = 10.0;
    const topOffset = 14.0;

    if (isUser) {
      path.moveTo(size.width - triangleWidth, topOffset);
      path.lineTo(size.width, topOffset + triangleHeight / 2);
      path.lineTo(size.width - triangleWidth, topOffset + triangleHeight);
    } else {
      path.moveTo(triangleWidth, topOffset);
      path.lineTo(0, topOffset + triangleHeight / 2);
      path.lineTo(triangleWidth, topOffset + triangleHeight);
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
