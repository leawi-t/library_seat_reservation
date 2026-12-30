// Generated with Claude, reviewed and modified by <your name>.
import 'dart:convert';

import '../../domain/ai_study_exception.dart';

/// The JSON Gemini is asked to return. A response schema does not guarantee
/// it, so every field is checked.
class AiStudyResponseDto {
  const AiStudyResponseDto({
    required this.refused,
    required this.summary,
    required this.keyConcepts,
    required this.syllabusRelevance,
  });

  /// Throws [AiMalformedOutputException] when [text] is not a JSON object.
  factory AiStudyResponseDto.parse(String? text) {
    if (text == null) throw const AiMalformedOutputException();
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const AiMalformedOutputException();
    }
    if (json is! Map<String, dynamic>) {
      throw const AiMalformedOutputException();
    }
    final concepts = json['keyConcepts'];
    return AiStudyResponseDto(
      refused: json['refused'] == true,
      summary: _asString(json['summary']),
      keyConcepts: [
        if (concepts is List<dynamic>)
          for (final concept in concepts)
            if (concept is String && concept.trim().isNotEmpty) concept.trim(),
      ],
      syllabusRelevance: _asString(json['syllabusRelevance']),
    );
  }

  final bool refused;
  final String summary;
  final List<String> keyConcepts;
  final String syllabusRelevance;

  static String _asString(Object? value) => value is String ? value.trim() : '';
}
