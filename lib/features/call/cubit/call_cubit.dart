import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

import '../../../core/api/api_constants.dart';
import '../../../core/api/api_service.dart';
import '../../../core/livekit/livekit_url.dart';
import 'call_state.dart';

class CallCubit extends Cubit<CallState> {
  final ApiService _api;

  Room? _room;
  Timer? _timer;
  int _seconds = 0;
  String? _interactionId;
  String? _agentName;
  EventsListener<RoomEvent>? _roomListener;
  bool _endingNotified = false;

  CallCubit(this._api) : super(const CallInitial());

  /// Called after the API response is received by HomeCubit.
  /// Joins the LiveKit room and starts the call.
  Future<void> joinCall({
    required String agentName,
    required String interactionId,
    required String livekitToken,
    required String livekitUrl,
  }) async {
    _agentName = agentName;
    _interactionId = interactionId;
    _endingNotified = false;
    _safeEmit(const CallConnecting());

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      _safeEmit(const CallError(
          'Microphone permission denied.\nGrant microphone access and try again.'));
      return;
    }

    final wsUrl = LiveKitUrl.normalize(livekitUrl);
    final urlError = LiveKitUrl.deviceReachabilityError(wsUrl);
    if (urlError != null) {
      _safeEmit(CallError(urlError));
      return;
    }

    if (kDebugMode) {
      debugPrint('LiveKit connect: $wsUrl (raw: $livekitUrl)');
    }

    try {
      _room = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );

      await _room!.prepareConnection(wsUrl, livekitToken);

      _roomListener = _room!.createListener();
      _roomListener!
        ..on<RoomDisconnectedEvent>((event) {
          // Ignore transient disconnects while LiveKit is reconnecting.
          if (_room?.connectionState == ConnectionState.reconnecting) {
            return;
          }
          if (state is CallActive || state is CallConnecting) {
            unawaited(_endCallLocally(notifyBackend: true));
          }
        })
        ..on<ParticipantConnectedEvent>((_) {
          unawaited(_startAllRemoteAudioTracks());
        })
        ..on<TrackSubscribedEvent>((event) {
          _startRemoteAudioIfNeeded(event.track);
          if (state is CallActive) {
            final s = state as CallActive;
            _safeEmit(s.copyWith(isAudioDetected: true));
          }
        })
        ..on<TrackUnsubscribedEvent>((event) {
          if (state is CallActive) {
            final s = state as CallActive;
            _safeEmit(s.copyWith(isAudioDetected: false));
          }
        });

      await _room!.connect(
        wsUrl,
        livekitToken,
        connectOptions: const ConnectOptions(
          autoSubscribe: true,
          timeouts: Timeouts(
            connection: Duration(seconds: 30),
            debounce: Duration(milliseconds: 100),
            publish: Duration(seconds: 15),
            subscribe: Duration(seconds: 15),
            peerConnection: Duration(seconds: 30),
            iceRestart: Duration(seconds: 10),
          ),
        ),
      );

      await Hardware.instance.setSpeakerphoneOn(true);

      await _room!.localParticipant?.setMicrophoneEnabled(true);
      await _startAllRemoteAudioTracks();

      _seconds = 0;
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _seconds++;
        if (state is CallActive) {
          _safeEmit(
              (state as CallActive).copyWith(elapsedSeconds: _seconds));
        }
      });

      _safeEmit(CallActive(
        agentName: agentName,
        interactionId: interactionId,
        isMuted: false,
        elapsedSeconds: 0,
      ));
    } catch (e) {
      await _disconnectRoom();
      _safeEmit(CallError('Failed to join call: ${_parseError(e)}'));
    }
  }

  Future<void> toggleMute() async {
    if (state is! CallActive) return;
    final s = state as CallActive;
    final newMuted = !s.isMuted;
    await _room?.localParticipant?.setMicrophoneEnabled(!newMuted);
    _safeEmit(s.copyWith(isMuted: newMuted));
  }

  /// Ends call, notifies backend, shows ended UI (same route — cubit stays alive).
  Future<void> hangUp() async {
    if (state is CallEnded) return;
    _timer?.cancel();
    _timer = null;

    final duration = _seconds;
    final name = _agentName ?? 'Agent';

    await _disconnectRoom();
    await _notifyBackendEnded();

    _safeEmit(CallEnded(agentName: name, durationSeconds: duration));
  }

  /// Cancel while still connecting — ends interaction and leaves call screen.
  Future<void> cancelConnecting() async {
    _timer?.cancel();
    _timer = null;
    await _disconnectRoom();
    await _notifyBackendEnded();
  }

  Future<void> _endCallLocally({required bool notifyBackend}) async {
    if (state is CallEnded) return;
    _timer?.cancel();
    _timer = null;
    final duration = _seconds;
    final name = _agentName ?? 'Agent';
    await _disconnectRoom();
    if (notifyBackend) {
      await _notifyBackendEnded();
    }
    _safeEmit(CallEnded(agentName: name, durationSeconds: duration));
  }

  void _safeEmit(CallState next) {
    if (!isClosed) emit(next);
  }

  Future<void> _startAllRemoteAudioTracks() async {
    final room = _room;
    if (room == null) return;
    for (final participant in room.remoteParticipants.values) {
      for (final pub in participant.audioTrackPublications) {
        _startRemoteAudioIfNeeded(pub.track);
      }
    }
  }

  void _startRemoteAudioIfNeeded(Track? track) {
    if (track is RemoteAudioTrack) {
      unawaited(track.start());
    }
  }

  Future<void> _disconnectRoom() async {
    _roomListener?.dispose();
    _roomListener = null;
    try {
      await _room?.disconnect();
    } catch (_) {}
    _room?.dispose();
    _room = null;
  }

  Future<void> _notifyBackendEnded() async {
    if (_endingNotified || _interactionId == null) return;
    _endingNotified = true;
    try {
      await _api.patch(
        ApiConstants.interaction(_interactionId!),
        body: {'status': 'ended'},
      );
    } catch (_) {}
  }

  String _parseError(dynamic e) {
    final raw = e.toString();
    if (raw.contains('localhost') || raw.contains('127.0.0.1')) {
      return LiveKitUrl.deviceReachabilityError('wss://localhost')!;
    }
    if (raw.contains('WebSocketException') ||
        raw.contains('signalingConnectionFailure') ||
        raw.contains('reconnectRetry') ||
        raw.contains('SocketException')) {
      return 'Cannot reach LiveKit server.\n'
          'Ensure LIVEKIT_URL on the backend is a public wss:// URL '
          'and the LiveKit server is running.';
    }
    if (raw.contains('401') || raw.contains('invalid token')) {
      return 'LiveKit token rejected. Start a new call.';
    }
    return raw.length > 120 ? '${raw.substring(0, 120)}...' : raw;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    unawaited(_disconnectRoom());
    return super.close();
  }
}
