import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/api/api_service.dart';
import '../auth/cubit/auth_cubit.dart';
import '../auth/login_screen.dart';
import '../call/cubit/call_cubit.dart';
import '../call/active_call_screen.dart';
import 'cubit/home_cubit.dart';
import 'cubit/home_state.dart';
import 'models/agent_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(ApiService()),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView>
    with SingleTickerProviderStateMixin {
  late AnimationController _callBtnController;
  late Animation<double> _callBtnScale;

  @override
  void initState() {
    super.initState();
    _callBtnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _callBtnScale = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _callBtnController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _callBtnController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeCubit, HomeState>(
      listener: (context, state) {
        if (state is HomeCallConnected) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BlocProvider(
                create: (_) => CallCubit(ApiService()),
                child: ActiveCallScreen(
                  agentName: state.agentName,
                  interactionId: state.interactionId,
                  livekitToken: state.livekitToken,
                  livekitUrl: state.livekitUrl,
                ),
              ),
            ),
          ).then((_) {
            // After returning from call, reload agents
            if (context.mounted) {
              context.read<HomeCubit>().loadAgents();
            }
          });
        } else if (state is HomeCallError) {
          _showCallError(context, state.message);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: Container(
          decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
          child: SafeArea(
            child: BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                return Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: _buildBody(context, state),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.border.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          // App Icon
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              gradient: AppTheme.blueGradient,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              Icons.phone_in_talk_rounded,
              size: 20.sp,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 12.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Voice Agent',
                style: GoogleFonts.inter(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                'Mock Client',
                style: GoogleFonts.inter(
                  fontSize: 11.sp,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Refresh button
          IconButton(
            key: const Key('refresh_button'),
            onPressed: () => context.read<HomeCubit>().loadAgents(),
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textSecondary),
            tooltip: 'Refresh agents',
          ),
          // Sign out
          IconButton(
            key: const Key('signout_button'),
            onPressed: () => _showSignOutDialog(context),
            icon: const Icon(Icons.logout_rounded, color: AppTheme.textSecondary),
            tooltip: 'Sign out',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, HomeState state) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 8.h),
          _buildStatsRow(state),
          SizedBox(height: 32.h),
          _buildCallButton(context, state),
          SizedBox(height: 32.h),
          _buildAgentsList(context, state),
        ],
      ),
    );
  }

  Widget _buildStatsRow(HomeState state) {
    int idleCount = 0;
    int inCallCount = 0;

    if (state is HomeLoaded) {
      idleCount = state.idleCount;
      inCallCount = state.inCallCount;
    }

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Idle Agents',
            value: state is HomeLoading ? '—' : '$idleCount',
            icon: Icons.check_circle_outline_rounded,
            color: AppTheme.success,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _StatCard(
            label: 'In Call',
            value: state is HomeLoading ? '—' : '$inCallCount',
            icon: Icons.call_rounded,
            color: AppTheme.mainBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildCallButton(BuildContext context, HomeState state) {
    final isConnecting = state is HomeCallConnecting;

    return Center(
      child: Column(
        children: [
          Text(
            isConnecting ? 'Connecting...' : 'Tap to Start a Call',
            style: GoogleFonts.inter(
              fontSize: 14.sp,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 24.h),

          // Main call button with pulse
          Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow rings
              if (!isConnecting)
                AnimatedBuilder(
                  animation: _callBtnScale,
                  builder: (_, __) {
                    return Container(
                      width: (140 * _callBtnScale.value).w,
                      height: (140 * _callBtnScale.value).w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.mainBlue.withOpacity(0.07),
                      ),
                    );
                  },
                ),
              Container(
                width: 116.w,
                height: 116.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.mainBlue.withOpacity(0.12),
                ),
              ),

              // Main button
              GestureDetector(
                key: const Key('call_button'),
                onTap: isConnecting
                    ? null
                    : () => context.read<HomeCubit>().startCall(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 96.w,
                  height: 96.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isConnecting
                        ? const LinearGradient(
                            colors: [Color(0xFF2A2A2A), Color(0xFF1A1A1A)],
                          )
                        : AppTheme.blueGradient,
                    boxShadow: [
                      BoxShadow(
                        color: (isConnecting
                                ? Colors.grey
                                : AppTheme.mainBlue)
                            .withOpacity(0.4),
                        blurRadius: 28,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: isConnecting
                      ? Center(
                          child: SizedBox(
                            width: 28.w,
                            height: 28.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          ),
                        )
                      : Icon(
                          Icons.phone_rounded,
                          size: 42.sp,
                          color: Colors.white,
                        ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Status hint
          if (state is HomeLoaded && state.idleCount == 0)
            Container(
              margin: EdgeInsets.only(top: 4.h),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppTheme.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 14.sp, color: AppTheme.warning),
                  SizedBox(width: 6.w),
                  Text(
                    'No idle agents available',
                    style: GoogleFonts.inter(
                      fontSize: 12.sp,
                      color: AppTheme.warning,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAgentsList(BuildContext context, HomeState state) {
    if (state is HomeLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Voice Agents'),
          SizedBox(height: 12.h),
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(AppTheme.mainBlue),
              ),
            ),
          ),
        ],
      );
    }

    if (state is HomeError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Voice Agents'),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppTheme.danger.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: AppTheme.danger, size: 20.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    state.message,
                    style: GoogleFonts.inter(
                      fontSize: 13.sp,
                      color: AppTheme.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final List<AgentModel> agents;
    if (state is HomeLoaded) {
      agents = state.agents;
    } else if (state is HomeCallError) {
      agents = state.agents;
    } else {
      agents = const [];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('Voice Agents'),
            const Spacer(),
            Text(
              '${agents.length} total',
              style: GoogleFonts.inter(
                fontSize: 12.sp,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        if (agents.isEmpty)
          Container(
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppTheme.border),
            ),
            child: Center(
              child: Text(
                'No voice agents found',
                style: GoogleFonts.inter(
                  fontSize: 14.sp,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
          )
        else
          ...agents.map((agent) => _AgentTile(agent: agent)),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
        color: AppTheme.textSecondary,
        letterSpacing: 0.5,
      ),
    );
  }

  void _showCallError(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: AppTheme.danger, size: 22.sp),
            SizedBox(width: 10.w),
            Text(
              'Call Failed',
              style: GoogleFonts.inter(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 14.sp,
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<HomeCubit>().resetToLoaded();
            },
            child: Text(
              'Dismiss',
              style: GoogleFonts.inter(
                color: AppTheme.mainBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: Text(
          'Sign Out',
          style: GoogleFonts.inter(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: GoogleFonts.inter(
            fontSize: 14.sp,
            color: AppTheme.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            key: const Key('confirm_signout_button'),
            onPressed: () {
              Navigator.of(context).pop();
              context.read<AuthCubit>().signOut().then((_) {
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                }
              });
            },
            child: Text(
              'Sign Out',
              style: GoogleFonts.inter(
                color: AppTheme.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stat Card ────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: color, size: 20.sp),
          ),
          SizedBox(width: 12.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.sp,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Agent Tile ───────────────────────────────────────────────────────────────
class _AgentTile extends StatelessWidget {
  final AgentModel agent;

  const _AgentTile({required this.agent});

  Color get _statusColor {
    if (agent.isIdle) return AppTheme.success;
    if (agent.isInCall) return AppTheme.mainBlue;
    return AppTheme.warning;
  }

  String get _statusLabel {
    if (agent.isIdle) return 'Idle';
    if (agent.isInCall) return 'In Call';
    return 'Paused';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: AppTheme.mainBlue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Center(
              child: Text(
                agent.name.isNotEmpty ? agent.name[0].toUpperCase() : 'A',
                style: GoogleFonts.inter(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.mainBlue,
                ),
              ),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agent.name,
                  style: GoogleFonts.inter(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  agent.agentType.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 10.sp,
                    color: AppTheme.textMuted,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          // Status badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: _statusColor.withOpacity(0.35)),
            ),
            child: Text(
              _statusLabel,
              style: GoogleFonts.inter(
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
                color: _statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
