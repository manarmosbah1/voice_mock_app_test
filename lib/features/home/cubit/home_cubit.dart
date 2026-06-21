import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/api/api_service.dart';
import '../../../core/api/api_constants.dart';
import '../models/agent_model.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final ApiService _api;

  HomeCubit(this._api) : super(const HomeInitial()) {
    loadAgents();
  }

  List<AgentModel> _lastAgents = [];

  Future<void> loadAgents() async {
    emit(const HomeLoading());
    try {
      final response = await _api.get(
        ApiConstants.dashboard,
      );
      final data = response.data as Map<String, dynamic>;
      final List agentsList = data['agents'] as List;
      _lastAgents = agentsList
          .map((e) => AgentModel.fromJson(e as Map<String, dynamic>))
          .where((a) => a.agentType == 'voice')
          .toList();
      emit(HomeLoaded(agents: _lastAgents));
    } catch (e) {
      emit(HomeError(_parseError(e)));
    }
  }

  Future<void> startCall() async {
    emit(const HomeCallConnecting());
    try {
      final response = await _api.post(
        ApiConstants.interactions,
        body: {'interaction_type': 'voice'},
      );
      final data = response.data as Map<String, dynamic>;
      final agent = data['agent'] as Map<String, dynamic>;

      emit(HomeCallConnected(
        interactionId: data['interaction_id'] as String,
        agentName: agent['name'] as String,
        livekitToken: data['livekit_token'] as String,
        livekitUrl: data['livekit_url'] as String,
      ));
    } catch (e) {
      emit(HomeCallError(message: _parseError(e), agents: _lastAgents));
    }
  }

  void resetToLoaded() {
    emit(HomeLoaded(agents: _lastAgents));
  }

  String _parseError(dynamic e) {
    final detail = _extractBackendDetail(e);
    if (detail != null) {
      if (detail.contains('No supervisor is actively monitoring')) {
        return 'No supervisor is actively monitoring.\nOpen the supervisor dashboard first.';
      }
      if (detail.contains('No idle agents')) {
        return 'No idle voice agents available.\nAll agents are busy or none exist.';
      }
      return detail;
    }

    if (e is DioException) {
      final status = e.response?.statusCode;
      if (status == 401) {
        return 'Session expired. Please sign in again.';
      }
      if (status == 403) {
        return 'Access denied. Check your account permissions.';
      }
      if (status != null && status >= 500) {
        return 'Server error ($status).\nThe backend failed to start the call. Check server logs and LiveKit config.';
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'Connection timed out. Check your network.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'Network error. Check your connection.';
      }
    }

    final raw = e.toString();
    if (raw.contains('SocketException') || raw.contains('network')) {
      return 'Network error. Check your connection.';
    }
    
    print('=== REAL ERROR ===\n$raw\n==================');
    return 'Failed: $raw';
  }

  String? _extractBackendDetail(dynamic e) {
    if (e is! DioException) return null;
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List && detail.isNotEmpty) {
        return detail
            .map((item) {
              if (item is Map && item['msg'] != null) {
                return item['msg'].toString();
              }
              return item.toString();
            })
            .join('\n');
      }
    }
    if (data is String && data.isNotEmpty && data != 'Internal Server Error') {
      return data;
    }
    return null;
  }
}
