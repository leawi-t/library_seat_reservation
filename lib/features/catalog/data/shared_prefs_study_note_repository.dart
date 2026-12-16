import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/study_note.dart';
import '../domain/study_note_repository.dart';

/// Keeps saved AI study notes in `shared_preferences`, so they are still
/// there after an app restart.
///
/// All notes share one versioned JSON document under [storageKey]:
/// `{"version": 1, "notes": [...]}`. `StudyNote` already has generated
/// `toJson`/`fromJson`, so this class only decides *where* it is stored.
class SharedPrefsStudyNoteRepository implements StudyNoteRepository {
  SharedPrefsStudyNoteRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String storageKey = 'study_notes.v1';
  static const int _version = 1;

  @override
  Future<List<StudyNote>> getNotes(String userId) async {
    final notes = _readAll().where((note) => note.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(notes);
  }

  @override
  Future<StudyNote?> getNoteById(String noteId) async {
    for (final note in _readAll()) {
      if (note.id == noteId) return note;
    }
    return null;
  }

  @override
  Future<void> saveNote(StudyNote note) async {
    final all = _readAll();
    final index = all.indexWhere((existing) => existing.id == note.id);
    if (index == -1) {
      all.insert(0, note);
    } else {
      all[index] = note;
    }
    await _writeAll(all);
  }

  @override
  Future<void> deleteNote(String noteId) async {
    final all = _readAll()..removeWhere((note) => note.id == noteId);
    await _writeAll(all);
  }

  /// Deletes every saved note (all users). Used to recover from stored data
  /// that can no longer be read.
  Future<void> clear() async {
    final removed = await _prefs.remove(storageKey);
    if (!removed) throw StateError('Could not reset study notes.');
  }

  /// A missing key is normal on first launch: it means "no notes yet".
  List<StudyNote> _readAll() {
    final source = _prefs.getString(storageKey);
    if (source == null) return [];

    final decoded = jsonDecode(source); // throws FormatException if invalid
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Study notes must be a JSON object');
    }
    if (decoded['version'] != _version) {
      throw FormatException(
        'Unknown study notes version: ${decoded['version']}',
      );
    }
    final items = decoded['notes'];
    if (items is! List) {
      throw const FormatException('"notes" must be a list');
    }
    try {
      return [
        for (final item in items)
          StudyNote.fromJson(item as Map<String, dynamic>),
      ];
    } on TypeError {
      // The generated fromJson casts every field; a wrong type lands here.
      throw const FormatException('A saved study note has the wrong shape');
    }
  }

  Future<void> _writeAll(List<StudyNote> notes) async {
    final saved = await _prefs.setString(
      storageKey,
      jsonEncode({
        'version': _version,
        'notes': [for (final note in notes) note.toJson()],
      }),
    );
    if (!saved) throw StateError('Could not save study notes.');
  }
}
