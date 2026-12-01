import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/event_repository.dart';
import '../../data/models/event_detail.dart';

final eventDetailProvider = FutureProvider.autoDispose.family<EventDetail, int>(
  (ref, eventId) => ref.watch(eventRepositoryProvider).detail(eventId),
  retry: (_, _) => null,
);
