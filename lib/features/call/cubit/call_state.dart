import 'package:equatable/equatable.dart';

abstract class CallState extends Equatable {
  const CallState();

  @override
  List<Object?> get props => [];
}

class CallInitial extends CallState {
  const CallInitial();
}

class CallConnecting extends CallState {
  const CallConnecting();
}

class CallActive extends CallState {
  final String agentName;
  final String interactionId;
  final bool isMuted;
  final int elapsedSeconds;
  final bool isAudioDetected;

  const CallActive({
    required this.agentName,
    required this.interactionId,
    this.isMuted = false,
    this.elapsedSeconds = 0,
    this.isAudioDetected = false,
  });

  CallActive copyWith({
    String? agentName,
    String? interactionId,
    bool? isMuted,
    int? elapsedSeconds,
    bool? isAudioDetected,
  }) {
    return CallActive(
      agentName: agentName ?? this.agentName,
      interactionId: interactionId ?? this.interactionId,
      isMuted: isMuted ?? this.isMuted,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      isAudioDetected: isAudioDetected ?? this.isAudioDetected,
    );
  }

  String get formattedTime {
    final m = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  List<Object?> get props => [agentName, interactionId, isMuted, elapsedSeconds, isAudioDetected];
}

class CallEnded extends CallState {
  final String agentName;
  final int durationSeconds;

  const CallEnded({
    required this.agentName,
    required this.durationSeconds,
  });

  String get formattedDuration {
    final m = (durationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (durationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  List<Object?> get props => [agentName, durationSeconds];
}

class CallError extends CallState {
  final String message;

  const CallError(this.message);

  @override
  List<Object?> get props => [message];
}
