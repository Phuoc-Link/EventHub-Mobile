import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/pagination/page_result.dart';
import '../../../../core/pagination/paginated_notifier.dart';
import '../../data/models/registered_event.dart';
import '../../data/registration_repository.dart';

final myRegistrationsProvider =
    NotifierProvider.autoDispose<
      MyRegistrationsController,
      PaginatedState<RegisteredEvent, Null>
    >(MyRegistrationsController.new);

class MyRegistrationsController
    extends PaginatedNotifier<RegisteredEvent, Null> {
  @override
  Null get initialFilters => null;

  @override
  Future<PageResult<RegisteredEvent>> fetchPage(Null filters, int page) {
    return ref.read(registrationRepositoryProvider).mine(page: page);
  }
}
