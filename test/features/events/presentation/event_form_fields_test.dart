import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/event_form_field_strings.dart';
import 'package:mobile/features/events/data/models/event_image.dart';
import 'package:mobile/features/events/presentation/widgets/image_picker_field.dart';
import 'package:mobile/features/events/presentation/widgets/schedule_form_tile.dart';

void main() {
  testWidgets('calendar prevents past days using the date in Vietnam', (
    tester,
  ) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ScheduleFormTile(
              date: null,
              startTime: null,
              endTime: null,
              location: '',
              capacity: '',
              onDateChanged: (value) => selected = value,
              onStartTimeChanged: (_) {},
              onEndTimeChanged: (_) {},
              onLocationChanged: (_) {},
              onCapacityChanged: (_) {},
              now: () => DateTime.utc(2026, 12, 4, 18),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text(EventFormFieldStrings.chooseDate));
    await tester.pumpAndSettle();

    final picker = find.byType(DatePickerDialog);
    expect(
      tester.widget<DatePickerDialog>(picker).firstDate,
      DateTime(2026, 12, 5),
    );
    final localizations = MaterialLocalizations.of(tester.element(picker));
    await tester.tap(find.text(localizations.okButtonLabel));
    await tester.pumpAndSettle();

    expect(selected, DateTime.utc(2026, 12, 5));
  });

  testWidgets(
    'cover type is derived from the bytes and preview can be removed',
    (tester) async {
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
      );
      EventImage? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => ImagePickerField(
                  image: selected,
                  onChanged: (image) => setState(() => selected = image),
                  pickImage: () async => XFile.fromData(
                    bytes,
                    mimeType: 'image/webp',
                    path: 'wrong-extension.webp',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text(EventFormFieldStrings.chooseCover));
      await tester.pumpAndSettle();

      expect(selected?.mimeType, 'image/png');
      expect(selected?.filename, 'cover.png');
      expect(find.byType(Image), findsOneWidget);

      await tester.tap(find.text(EventFormFieldStrings.removeCover));
      await tester.pumpAndSettle();

      expect(selected, isNull);
      expect(find.text(EventFormFieldStrings.chooseCover), findsOneWidget);
    },
  );

  testWidgets('cover rejects invalid bytes despite a valid filename', (
    tester,
  ) async {
    await _expectCoverError(
      tester,
      Uint8List.fromList(utf8.encode('Nội dung không phải ảnh PNG')),
      EventFormFieldStrings.unsupportedCover,
    );
  });

  testWidgets('cover rejects files over 5120 KiB', (tester) async {
    await _expectCoverError(
      tester,
      Uint8List(5120 * 1024 + 1),
      EventFormFieldStrings.tooLargeCover,
    );
  });
}

Future<void> _expectCoverError(
  WidgetTester tester,
  Uint8List bytes,
  String expectedError,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ImagePickerField(
          image: null,
          onChanged: (_) => fail('An invalid image must not be selected.'),
          pickImage: () async => XFile.fromData(bytes, path: 'cover.png'),
        ),
      ),
    ),
  );

  await tester.tap(find.text(EventFormFieldStrings.chooseCover));
  await tester.pumpAndSettle();

  expect(find.text(expectedError), findsOneWidget);
  expect(find.text(EventFormFieldStrings.chooseCover), findsOneWidget);
}
