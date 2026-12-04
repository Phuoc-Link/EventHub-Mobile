import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/place_search_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/place_suggestion.dart';
import 'package:mobile/features/events/presentation/widgets/place_search_sheet.dart';
import 'package:mocktail/mocktail.dart';

class _Events extends Mock implements EventRepository {}

void main() {
  testWidgets(
    'debounces queries and leaves manual entry available on failure',
    (tester) async {
      final events = _Events();
      final earlier = Completer<List<PlaceSuggestion>>();
      final current = Completer<List<PlaceSuggestion>>();
      when(
        () => events.autocompletePlaces(
          'nhà văn',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) => earlier.future);
      when(
        () => events.autocompletePlaces(
          'nhà văn hóa',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) => current.future);
      when(
        () => events.autocompletePlaces(
          'hội trường',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiException(
          httpStatus: 503,
          code: 'PLACES_UNAVAILABLE',
          message: 'Tìm kiếm tạm gián đoạn.',
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [eventRepositoryProvider.overrideWithValue(events)],
          child: const MaterialApp(home: Scaffold(body: PlaceSearchSheet())),
        ),
      );
      final query = find.byType(TextField);

      await tester.enterText(query, 'nh');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(PlaceSearchStrings.queryLength), findsOneWidget);
      verifyZeroInteractions(events);

      await tester.enterText(query, 'nhà văn');
      await tester.pump(const Duration(milliseconds: 399));
      verifyZeroInteractions(events);
      await tester.pump(const Duration(milliseconds: 1));
      verify(
        () => events.autocompletePlaces(
          'nhà văn',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);

      await tester.enterText(query, 'nhà văn hóa');
      await tester.pump(const Duration(milliseconds: 400));
      current.complete(const [
        PlaceSuggestion(
          placeId: 'new',
          mainText: 'Nhà văn hóa',
          secondaryText: 'Cần Thơ',
        ),
      ]);
      await tester.pumpAndSettle();
      earlier.complete(const [
        PlaceSuggestion(
          placeId: 'old',
          mainText: 'Nhà văn cũ',
          secondaryText: '',
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Nhà văn hóa'), findsOneWidget);
      expect(find.text('Nhà văn cũ'), findsNothing);

      await tester.enterText(query, 'hội trường');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(PlaceSearchStrings.unavailable), findsOneWidget);
      expect(find.text('Nhà văn hóa'), findsNothing);
    },
  );
}
