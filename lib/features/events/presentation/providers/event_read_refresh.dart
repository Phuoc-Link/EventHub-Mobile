import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../registrations/presentation/providers/my_registrations_provider.dart';
import 'explore_provider.dart';
import 'my_events_provider.dart';

void refreshEventLists(Ref ref) {
  // Giữ bộ lọc hiện tại và bỏ kết quả tải dở có từ trước khi sự kiện thay đổi.
  if (ref.read(exploreProvider.exists)) {
    unawaited(ref.read(exploreProvider.notifier).refresh(supersede: true));
  }
  if (ref.read(myEventsProvider.exists)) {
    unawaited(ref.read(myEventsProvider.notifier).refresh(supersede: true));
  }
  if (ref.read(myRegistrationsProvider.exists)) {
    unawaited(
      ref.read(myRegistrationsProvider.notifier).refresh(supersede: true),
    );
  }
}
