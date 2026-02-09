import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../theme/app_theme.dart';

class AudioPlayerBar extends StatefulWidget {
  final String audioUrl;
  final bool isUser;

  const AudioPlayerBar({
    super.key,
    required this.audioUrl,
    this.isUser = false,
  });

  @override
  State<AudioPlayerBar> createState() => _AudioPlayerBarState();
}

class _AudioPlayerBarState extends State<AudioPlayerBar>
    with SingleTickerProviderStateMixin {
  final _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;

  late AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      setState(() => _isPlaying = playing);
      if (playing) {
        _waveCtrl.repeat();
      } else {
        _waveCtrl.stop();
        _waveCtrl.reset();
      }
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    // 预加载时长，不播放
    _loadDuration();
  }

  Future<void> _loadDuration() async {
    try {
      await _player.setSource(UrlSource(widget.audioUrl));
      final d = await _player.getDuration();
      if (d != null && mounted) {
        setState(() => _duration = d);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(widget.audioUrl));
    }
  }

  /// 根据时长计算语音条宽度（微信风格：时长越长越宽）
  double _calcWidth() {
    final secs = _duration.inSeconds;
    if (secs <= 0) return 70;
    // 最小70，最大200，每秒增加约4px
    return (70 + secs * 4).clamp(70, 200).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.isUser
        ? AppColors.userText.withValues(alpha: 0.6)
        : AppColors.voiceWave;
    final secs = _duration.inSeconds;
    final durationText = secs > 0 ? '$secs"' : '';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: SizedBox(
        width: _calcWidth(),
        child: Row(
          mainAxisSize: MainAxisSize.max,
          children: widget.isUser
              ? [
                  // 用户侧：时长 + 空白撑开 + 声波（朝左）
                  if (durationText.isNotEmpty)
                    Text(
                      durationText,
                      style: TextStyle(color: iconColor, fontSize: 14),
                    ),
                  const Spacer(),
                  _buildWaveIcon(iconColor, flip: true),
                ]
              : [
                  // AI侧：声波（朝右）+ 空白撑开 + 时长
                  _buildWaveIcon(iconColor, flip: false),
                  const Spacer(),
                  if (durationText.isNotEmpty)
                    Text(
                      durationText,
                      style: TextStyle(color: iconColor, fontSize: 14),
                    ),
                ],
        ),
      ),
    );
  }

  Widget _buildWaveIcon(Color color, {required bool flip}) {
    return AnimatedBuilder(
      animation: _waveCtrl,
      builder: (_, __) {
        return Transform(
          alignment: Alignment.center,
          transform: flip ? Matrix4.rotationY(3.14159) : Matrix4.identity(),
          child: CustomPaint(
            size: const Size(22, 22),
            painter: _VoiceWavePainter(
              color: color,
              progress: _isPlaying ? _waveCtrl.value : 1.0,
            ),
          ),
        );
      },
    );
  }
}

class _VoiceWavePainter extends CustomPainter {
  final Color color;
  final double progress;

  _VoiceWavePainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.3;
    final cy = size.height / 2;

    final radii = [6.0, 11.0, 16.0];
    for (var i = 0; i < radii.length; i++) {
      // 动画时逐个点亮弧线
      final step = (i + 1) / radii.length;
      final visible = progress >= step || progress == 1.0;
      paint.color = visible ? color : color.withValues(alpha: 0.25);

      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: radii[i]),
        -0.55,
        1.1,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceWavePainter old) =>
      old.progress != progress || old.color != color;
}
