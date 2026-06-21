import 'package:equatable/equatable.dart';
import '../models/agent_model.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final List<AgentModel> agents;

  const HomeLoaded({required this.agents});

  int get idleCount => agents.where((a) => a.isIdle).length;
  int get inCallCount => agents.where((a) => a.isInCall).length;

  @override
  List<Object?> get props => [agents];
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);

  @override
  List<Object?> get props => [message];
}

class HomeCallConnecting extends HomeState {
  const HomeCallConnecting();
}

class HomeCallConnected extends HomeState {
  final String interactionId;
  final String agentName;
  final String livekitToken;
  final String livekitUrl;

  const HomeCallConnected({
    required this.interactionId,
    required this.agentName,
    required this.livekitToken,
    required this.livekitUrl,
  });

  @override
  List<Object?> get props => [interactionId, agentName, livekitToken, livekitUrl];
}

class HomeCallError extends HomeState {
  final String message;
  final List<AgentModel> agents;

  const HomeCallError({required this.message, required this.agents});

  @override
  List<Object?> get props => [message, agents];
}
