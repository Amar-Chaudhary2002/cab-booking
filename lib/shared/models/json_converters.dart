import 'package:json_annotation/json_annotation.dart';

import '../enums/app_enums.dart';
import '../enums/ride_category.dart';
import '../enums/ride_status.dart';

/// Converts domain enums to their wire format and back.
///
/// Converters live in the data layer so the shared enums stay free of
/// serialization annotations.
///
/// * [WireCase.screamingSnake]: `driverAssigned` <-> `DRIVER_ASSIGNED`
/// * [WireCase.snake]: `inProgress` <-> `in_progress`
enum WireCase { snake, screamingSnake }

abstract class EnumWireConverter<E extends Enum>
    implements JsonConverter<E, String> {
  const EnumWireConverter(this.values, this.wireCase);

  final List<E> values;
  final WireCase wireCase;

  @override
  E fromJson(String json) {
    for (final value in values) {
      if (_encode(value.name) == json) return value;
    }
    throw FormatException('Unknown ${E.toString()} value "$json"');
  }

  @override
  String toJson(E object) => _encode(object.name);

  String _encode(String camel) {
    final snake = camel.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => '_${m.group(0)!.toLowerCase()}',
    );
    return wireCase == WireCase.screamingSnake ? snake.toUpperCase() : snake;
  }
}

class RideStatusConverter extends EnumWireConverter<RideStatus> {
  const RideStatusConverter()
    : super(RideStatus.values, WireCase.screamingSnake);
}

class RideCategoryConverter extends EnumWireConverter<RideCategory> {
  const RideCategoryConverter() : super(RideCategory.values, WireCase.snake);
}

class PaymentMethodTypeConverter extends EnumWireConverter<PaymentMethodType> {
  const PaymentMethodTypeConverter()
    : super(PaymentMethodType.values, WireCase.snake);
}

class PaymentStatusConverter extends EnumWireConverter<PaymentStatus> {
  const PaymentStatusConverter() : super(PaymentStatus.values, WireCase.snake);
}

class TransactionTypeConverter extends EnumWireConverter<TransactionType> {
  const TransactionTypeConverter()
    : super(TransactionType.values, WireCase.snake);
}

class SavedPlaceTypeConverter extends EnumWireConverter<SavedPlaceType> {
  const SavedPlaceTypeConverter()
    : super(SavedPlaceType.values, WireCase.snake);
}

class NotificationTypeConverter extends EnumWireConverter<NotificationType> {
  const NotificationTypeConverter()
    : super(NotificationType.values, WireCase.snake);
}

class SupportCategoryConverter extends EnumWireConverter<SupportCategory> {
  const SupportCategoryConverter()
    : super(SupportCategory.values, WireCase.snake);
}

class SupportTicketStatusConverter
    extends EnumWireConverter<SupportTicketStatus> {
  const SupportTicketStatusConverter()
    : super(SupportTicketStatus.values, WireCase.snake);
}

class SupportMessageSenderConverter
    extends EnumWireConverter<SupportMessageSender> {
  const SupportMessageSenderConverter()
    : super(SupportMessageSender.values, WireCase.snake);
}
