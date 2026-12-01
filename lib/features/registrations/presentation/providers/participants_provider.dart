import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/pagination/page_result.dart';
import '../../../../core/pagination/paginated_notifier.dart';
import '../../data/models/participant_model.dart';
import '../../data/registration_repository.dart';

typedef NumberedParticipant = ({int number, ParticipantModel participant});

final participantsProvider = NotifierProvider.autoDispose
    .family<
      ParticipantsController,
      PaginatedState<NumberedParticipant, Null>,
      int
    >(ParticipantsController.new);

class ParticipantsController
    extends PaginatedNotifier<NumberedParticipant, Null> {
  ParticipantsController(this._scheduleId);

  final int _scheduleId;

  @override
  Null get initialFilters => null;

  @override
  Future<PageResult<NumberedParticipant>> fetchPage(
    Null filters,
    int page,
  ) async {
    final result = await ref
        .read(registrationRepositoryProvider)
        .participants(_scheduleId, page: page);
    // STT dựa trên kích thước trang của API, kể cả khi một trang trả ít dòng.
    final first = (result.currentPage - 1) * result.perPage + 1;
    return PageResult(
      items: [
        for (final (index, participant) in result.items.indexed)
          (number: first + index, participant: participant),
      ],
      currentPage: result.currentPage,
      perPage: result.perPage,
      lastPage: result.lastPage,
      total: result.total,
      next: result.next,
      first: result.first,
      last: result.last,
      prev: result.prev,
    );
  }
}
