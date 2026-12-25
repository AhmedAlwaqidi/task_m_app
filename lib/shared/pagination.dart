import 'package:equatable/equatable.dart';

/// Metadata returned by paginated API endpoints.
class PaginationMeta extends Equatable {
  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>? ?? json;
    return PaginationMeta(
      currentPage: (meta['current_page'] as num).toInt(),
      perPage: (meta['per_page'] as num).toInt(),
      total: (meta['total'] as num).toInt(),
      lastPage: (meta['last_page'] as num).toInt(),
    );
  }

  @override
  List<Object?> get props => [currentPage, perPage, total, lastPage];
}

/// A page of items plus optional pagination [meta].
class PaginatedResult<T> {
  const PaginatedResult({required this.items, this.meta});

  final List<T> items;
  final PaginationMeta? meta;
}
