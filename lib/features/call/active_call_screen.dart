import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../call/cubit/call_cubit.dart';
import '../call/cubit/call_state.dart';

class ActiveCallScreen extends StatefulWidget {
  final String agentName;
  final String interactionId;
  final String livekitToken;
  final String livekitUrl;

  const ActiveCallScreen({
    super.key,
    required this.agentName,
    required this.interactionId,
    required this.livekitToken,
    required this.livekitUrl,
  });

  @override
  State<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _orbController;
  late Animation<double> _pulseAnim;
  late Animation<double> _orbAnim;

  @override
  void initState() {
    super.initState();

    // Pulse ring animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: false);

    _pulseAnim = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeOut,
    );

    // Orb breathing animation
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _orbAnim = CurvedAnimation(
      parent: _orbController,
      curve: Curves.easeInOut,
    );

    // Start the call
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CallCubit>().joinCall(
            agentName: widget.agentName,
            interactionId: widget.interactionId,
            livekitToken: widget.livekitToken,
            livekitUrl: widget.livekitUrl,
          );
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _orbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CallCubit, CallState>(
      builder: (context, state) {
        if (state is CallEnded) {
          return CallEndedScreen(
            agentName: state.agentName,
            duration: state.formattedDuration,
            onBackToHome: () => Navigator.of(context).pop(),
          );
        }

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A1628), Color(0xFF0D1117)],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, state),
                  Expanded(child: _buildCallBody(context, state)),
                  _buildBottomControls(context, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, CallState state) {
    String statusText = 'Connecting...';
    Color statusColor = AppTheme.warning;

    if (state is CallActive) {
      statusText = 'Connected';
      statusColor = AppTheme.success;
    } else if (state is CallError) {
      statusText = 'Error';
      statusColor = AppTheme.danger;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Row(
        children: [
          // Back / hang up minimal
          GestureDetector(
            onTap: () => _onBackPressed(context, state),
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppTheme.border),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppTheme.textSecondary,
                size: 18.sp,
              ),
            ),
          ),
          const Spacer(),
          // Status badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: statusColor.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LiveDot(color: statusColor),
                SizedBox(width: 6.w),
                Text(
                  statusText,
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallBody(BuildContext context, CallState state) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // ─── Agent Name ───────────────────────────────────────────────
        Text(
          state is CallActive ? state.agentName : widget.agentName,
          style: GoogleFonts.inter(
            fontSize: 26.sp,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Voice AI Agent',
          style: GoogleFonts.inter(
            fontSize: 13.sp,
            color: AppTheme.textSecondary,
          ),
        ),
        SizedBox(height: 48.h),

        // ─── Animated Orb ─────────────────────────────────────────────
        _buildAnimatedOrb(state),

        SizedBox(height: 40.h),

        // ─── Timer ────────────────────────────────────────────────────
        if (state is CallActive) ...[
          Text(
            state.formattedTime,
            style: GoogleFonts.inter(
              fontSize: 40.sp,
              fontWeight: FontWeight.w200,
              color: AppTheme.textPrimary,
              letterSpacing: 4,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Duration',
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              color: AppTheme.textMuted,
              letterSpacing: 1.5,
            ),
          ),
        ] else if (state is CallConnecting) ...[
          Text(
            'Connecting...',
            style: GoogleFonts.inter(
              fontSize: 18.sp,
              color: AppTheme.textSecondary,
            ),
          ),
        ] else if (state is CallError) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.w),
            child: Text(
              state.message,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14.sp,
                color: AppTheme.danger,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Go Back',
              style: GoogleFonts.inter(
                fontSize: 14.sp,
                color: AppTheme.mainBlue,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAnimatedOrb(CallState state) {
    final isActive = state is CallActive;
    final isConnecting = state is CallConnecting;

    return SizedBox(
      width: 220.w,
      height: 220.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulse rings (only when active)
          if (isActive)
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, __) {
                return _PulseRing(
                  progress: _pulseAnim.value,
                  color: AppTheme.mainBlue,
                  maxRadius: 110.w,
                );
              },
            ),
          if (isActive)
            AnimatedBuilder(
              animation: _pulseAnim,
              builder: (_, __) {
                final offset = (_pulseAnim.value + 0.4) % 1.0;
                return _PulseRing(
                  progress: offset,
                  color: AppTheme.mainBlue,
                  maxRadius: 110.w,
                );
              },
            ),

          // Main orb
          AnimatedBuilder(
            animation: _orbAnim,
            builder: (_, __) {
              final scale = isActive ? (1.0 + _orbAnim.value * 0.06) : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 140.w,
                  height: 140.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: isConnecting
                          ? [
                              AppTheme.warning.withOpacity(0.8),
                              AppTheme.warning.withOpacity(0.2),
                            ]
                          : isActive
                              ? [
                                  AppTheme.mainBlue.withOpacity(0.9),
                                  const Color(0xFF1A3A7C),
                                ]
                              : [
                                  AppTheme.danger.withOpacity(0.7),
                                  AppTheme.danger.withOpacity(0.2),
                                ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isConnecting
                                ? AppTheme.warning
                                : isActive
                                    ? AppTheme.mainBlue
                                    : AppTheme.danger)
                            .withOpacity(0.4),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: isConnecting
                      ? Center(
                          child: SizedBox(
                            width: 36.w,
                            height: 36.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          ),
                        )
                      : Center(
                          child: Icon(
                            Icons.phone_in_talk_rounded,
                            size: 54.sp,
                            color: Colors.white,
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(BuildContext context, CallState state) {
    final isActive = state is CallActive;
    final isMuted = state is CallActive && state.isMuted;

    return Container(
      padding: EdgeInsets.fromLTRB(32.w, 24.h, 32.w, 40.h),
      child: Column(
        children: [
          // Waveform indicator (when active and not muted)
          if (isActive && !isMuted)
            Padding(
              padding: EdgeInsets.only(bottom: 24.h),
              child: const _WaveformWidget(),
            ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // ─── Mute Button ────────────────────────────────────────
              _ControlButton(
                key: const Key('mute_button'),
                icon: isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                label: isMuted ? 'Unmute' : 'Mute',
                color: isMuted ? AppTheme.warning : AppTheme.textSecondary,
                backgroundColor: isMuted
                    ? AppTheme.warning.withOpacity(0.15)
                    : AppTheme.surface,
                onTap: isActive
                    ? () => context.read<CallCubit>().toggleMute()
                    : null,
              ),

              // ─── Hang Up Button ──────────────────────────────────────
              GestureDetector(
                key: const Key('hangup_button'),
                onTap: isActive ||
                        state is CallError ||
                        state is CallConnecting
                    ? () => _onHangUp(context, state)
                    : null,
                child: Container(
                  width: 80.w,
                  height: 80.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.dangerGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.danger.withOpacity(0.45),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.call_end_rounded,
                    color: Colors.white,
                    size: 36.sp,
                  ),
                ),
              ),

              // ─── Speaker Button (placeholder for future) ────────────
              const _ControlButton(
                icon: Icons.volume_up_rounded,
                label: 'Speaker',
                color: AppTheme.textSecondary,
                backgroundColor: AppTheme.surface,
                onTap: null, // placeholder
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _onBackPressed(BuildContext context, CallState state) async {
    if (state is CallActive) {
      await context.read<CallCubit>().hangUp();
    } else if (state is CallConnecting) {
      await context.read<CallCubit>().cancelConnecting();
      if (context.mounted) Navigator.of(context).pop();
    } else if (state is CallError) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _onHangUp(BuildContext context, CallState state) async {
    if (state is CallError || state is CallConnecting) {
      if (state is CallConnecting) {
        await context.read<CallCubit>().cancelConnecting();
      }
      if (context.mounted) Navigator.of(context).pop();
    } else {
      await context.read<CallCubit>().hangUp();
    }
  }
}

// ─── Pulse Ring Painter ────────────────────────────────────────────────────────
class _PulseRing extends StatelessWidget {
  final double progress;
  final Color color;
  final double maxRadius;

  const _PulseRing({
    required this.progress,
    required this.color,
    required this.maxRadius,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(maxRadius * 2, maxRadius * 2),
      painter: _PulseRingPainter(
        progress: progress,
        color: color,
        maxRadius: maxRadius,
      ),
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double maxRadius;

  _PulseRingPainter({
    required this.progress,
    required this.color,
    required this.maxRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = maxRadius * progress;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    final paint = Paint()
      ..color = color.withOpacity(opacity * 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_PulseRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ─── Live Dot ─────────────────────────────────────────────────────────────────
class _LiveDot extends StatefulWidget {
  final Color color;
  const _LiveDot({required this.color});

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _a = Tween<double>(begin: 0.4, end: 1.0).animate(_c);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withOpacity(_a.value),
        ),
      ),
    );
  }
}

// ─── Control Button ───────────────────────────────────────────────────────────
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;
  final VoidCallback? onTap;

  const _ControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58.w,
              height: 58.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: backgroundColor,
                border: Border.all(color: AppTheme.border),
              ),
              child: Icon(icon, color: color, size: 26.sp),
            ),
            SizedBox(height: 8.h),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.sp,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Waveform Widget ─────────────────────────────────────────────────────────
class _WaveformWidget extends StatefulWidget {
  const _WaveformWidget();

  @override
  State<_WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<_WaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: false);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        return CustomPaint(
          size: Size(160.w, 36.h),
          painter: _WaveformPainter(progress: _c.value),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double progress;
  _WaveformPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.mainBlue.withOpacity(0.7)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    const barCount = 18;
    final barWidth = size.width / barCount;
    final centerY = size.height / 2;

    for (int i = 0; i < barCount; i++) {
      final x = i * barWidth + barWidth / 2;
      final phase = (i / barCount + progress) * 2 * math.pi;
      final height =
          (math.sin(phase) * 0.5 + 0.5) * size.height * 0.7 + size.height * 0.1;
      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.progress != progress;
}

// ─── Call Ended Screen ────────────────────────────────────────────────────────
class CallEndedScreen extends StatelessWidget {
  final String agentName;
  final String duration;
  final VoidCallback onBackToHome;

  const CallEndedScreen({
    super.key,
    required this.agentName,
    required this.duration,
    required this.onBackToHome,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icon
                  Container(
                    width: 100.w,
                    height: 100.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Icon(
                      Icons.call_end_rounded,
                      size: 44.sp,
                      color: AppTheme.danger,
                    ),
                  ),
                  SizedBox(height: 28.h),

                  Text(
                    'Call Ended',
                    style: GoogleFonts.inter(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    agentName,
                    style: GoogleFonts.inter(
                      fontSize: 15.sp,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // Duration card
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 28.w, vertical: 20.h),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          color: AppTheme.mainBlue,
                          size: 22.sp,
                        ),
                        SizedBox(width: 10.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Call Duration',
                              style: GoogleFonts.inter(
                                fontSize: 11.sp,
                                color: AppTheme.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              duration,
                              style: GoogleFonts.inter(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 48.h),

                  // Back to home
                  GestureDetector(
                    key: const Key('back_to_home_button'),
                    onTap: onBackToHome,
                    child: Container(
                      width: double.infinity,
                      height: 52.h,
                      decoration: BoxDecoration(
                        gradient: AppTheme.blueGradient,
                        borderRadius: BorderRadius.circular(14.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.mainBlue.withOpacity(0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'Back to Home',
                          style: GoogleFonts.inter(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
