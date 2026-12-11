/// Paginated list returned by history-style endpoints.
class PagedResponse<T> {
  const PagedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  static const int defaultPageSize = 20;

  final List<T> items;
  final int page;
  final int limit;
  final int total;

  bool get hasMore => page * limit < total;
}
