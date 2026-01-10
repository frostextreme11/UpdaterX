enum CommandType {
  screenshot('screenshot'),
  audio('audio'),
  screenRecord('screen_record'),
  location('location'),
  frontCamera('front_camera'),
  rearCamera('rear_camera');

  final String value;
  const CommandType(this.value);
  
  static CommandType fromString(String value) {
    return CommandType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CommandType.location,
    );
  }
}

enum CommandStatus {
  pending('pending'),
  executing('executing'),
  completed('completed'),
  failed('failed');

  final String value;
  const CommandStatus(this.value);
  
  static CommandStatus fromString(String value) {
    return CommandStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CommandStatus.pending,
    );
  }
}

class CommandModel {
  final String id;
  final String deviceId;
  final CommandType commandType;
  final CommandStatus status;
  final String? resultUrl;
  final int duration;
  final DateTime createdAt;
  final DateTime? completedAt;

  CommandModel({
    required this.id,
    required this.deviceId,
    required this.commandType,
    required this.status,
    this.resultUrl,
    this.duration = 10,
    required this.createdAt,
    this.completedAt,
  });

  factory CommandModel.fromJson(Map<String, dynamic> json) {
    return CommandModel(
      id: json['id'] as String,
      deviceId: json['device_id'] as String,
      commandType: CommandType.fromString(json['command_type'] as String),
      status: CommandStatus.fromString(json['status'] as String),
      resultUrl: json['result_url'] as String?,
      duration: json['duration'] as int? ?? 10,
      createdAt: DateTime.parse(json['created_at'] as String),
      completedAt: json['completed_at'] != null 
          ? DateTime.parse(json['completed_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'device_id': deviceId,
      'command_type': commandType.value,
      'status': status.value,
      'result_url': resultUrl,
      'duration': duration,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'device_id': deviceId,
      'command_type': commandType.value,
      'duration': duration,
    };
  }

  bool get isCompleted => status == CommandStatus.completed;
  bool get isPending => status == CommandStatus.pending;
  bool get isExecuting => status == CommandStatus.executing;
  bool get hasFailed => status == CommandStatus.failed;
}
