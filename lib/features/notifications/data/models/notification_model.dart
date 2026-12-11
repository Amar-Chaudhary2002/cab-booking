import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';

part 'notification_model.g.dart';

@JsonSerializable()
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.rideId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationModelFromJson(json);

  final String id;
  final String title;
  final String body;
  @NotificationTypeConverter()
  final NotificationType type;
  final bool isRead;
  final DateTime createdAt;
  final String? rideId;

  Map<String, dynamic> toJson() => _$NotificationModelToJson(this);
}
