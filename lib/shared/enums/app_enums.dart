enum PaymentMethodType {
  cash(displayName: 'Cash'),
  upi(displayName: 'UPI'),
  wallet(displayName: 'Ryvo Wallet'),
  card(displayName: 'Card');

  const PaymentMethodType({required this.displayName});

  final String displayName;
}

enum PaymentStatus { success, failed, pending }

enum TransactionType { credit, debit }

enum SavedPlaceType { home, work, other }

enum NotificationType { ride, payment, promotion, system }

enum SupportCategory {
  ride(displayName: 'Ride issue'),
  payment(displayName: 'Payment & fare'),
  account(displayName: 'Account'),
  safety(displayName: 'Safety'),
  other(displayName: 'Other');

  const SupportCategory({required this.displayName});

  final String displayName;
}

enum SupportTicketStatus { open, inProgress, resolved }

enum SupportMessageSender { user, agent }
