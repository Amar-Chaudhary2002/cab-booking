/// Review state of a driver account (`approval_status`) or a document
/// (`verification_status`).
enum ReviewStatus {
  pending,
  approved,
  rejected;

  static ReviewStatus parse(String? value) => switch (value?.toLowerCase()) {
    'approved' => ReviewStatus.approved,
    'rejected' => ReviewStatus.rejected,
    _ => ReviewStatus.pending,
  };

  /// Wire value, e.g. for `?approval_status=pending`.
  String get value => name;

  String get label => switch (this) {
    ReviewStatus.pending => 'Pending',
    ReviewStatus.approved => 'Approved',
    ReviewStatus.rejected => 'Rejected',
  };
}
