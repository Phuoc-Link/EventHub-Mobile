import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/pagination/page_result.dart';
import '../../../../core/pagination/paginated_notifier.dart';
import '../../data/event_repository.dart';
import '../../data/models/my_event_summary.dart';

final myEventsProvider =
    NotifierProvider.autoDispose<
      MyEventsController,
      PaginatedState<MyEventSummary, Null>
    >(MyEventsController.new);

class MyEventsController extends PaginatedNotifier<MyEventSummary, Null> {
  @override
  Null get initialFilters => null;

  @override
  Future<PageResult<MyEventSummary>> fetchPage(Null filters, int page) {
    return ref.read(eventRepositoryProvider).myEvents(page: page);
  }
}
