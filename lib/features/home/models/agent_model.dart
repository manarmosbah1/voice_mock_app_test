import 'package:equatable/equatable.dart';

class AgentModel extends Equatable {
  final String id;
  final String name;
  final String agentType;
  final String status;

  const AgentModel({
    required this.id,
    required this.name,
    required this.agentType,
    required this.status,
  });

  factory AgentModel.fromJson(Map<String, dynamic> json) => AgentModel(
        id: json['id'] as String,
        name: json['name'] as String,
        agentType: json['agent_type'] as String,
        status: json['status'] as String,
      );

  bool get isIdle => status == 'idle';
  bool get isInCall => status == 'in_call';
  bool get isPaused => status == 'paused';

  @override
  List<Object?> get props => [id, name, agentType, status];
}
