import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/pagination/page_result.dart';
import '../../../../core/pagination/paginated_notifier.dart';
import '../../data/event_repository.dart';
import '../../data/models/event_summary.dart';

final class ExploreFilters {
  const ExploreFilters({
    this.query = '',
    this.status,
    this.startDate,
    this.endDate,
  });

  final String query;
  final EventStatus? status;
  final String? startDate;
  final String? endDate;

  @override
  bool operator ==(Object other) =>
      other is ExploreFilters &&
      other.query == query &&
      other.status == status &&
      other.startDate == startDate &&
      other.endDate == endDate;

  @override
  int get hashCode => Object.hash(query, status, startDate, endDate);
}

final exploreProvider =
    NotifierProvider.autoDispose<
      ExploreController,
      PaginatedState<EventSummary, ExploreFilters>
    >(ExploreController.new);

class ExploreController
    extends PaginatedNotifier<EventSummary, ExploreFilters> {
  @override
  ExploreFilters get initialFilters => const ExploreFilters();

  @override
  Future<PageResult<EventSummary>> fetchPage(ExploreFilters filters, int page) {
    return ref
        .read(eventRepositoryProvider)
        .discover(
          page: page,
          query: filters.query,
          status: filters.status,
          startDate: filters.startDate,
          endDate: filters.endDate,
        );
  }
}
