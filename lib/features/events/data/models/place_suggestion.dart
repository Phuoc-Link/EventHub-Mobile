final class PlaceSuggestion {
  const PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
  });

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    if (json
        case {
          'place_id': final String placeId,
          'main_text': final String mainText,
          'secondary_text': final String secondaryText,
        }
        when placeId.isNotEmpty && mainText.isNotEmpty) {
      return PlaceSuggestion(
        placeId: placeId,
        mainText: mainText,
        secondaryText: secondaryText,
      );
    }
    throw const FormatException('Invalid place suggestion.');
  }

  final String placeId;
  final String mainText;
  final String secondaryText;
}
