import 'package:hive/hive.dart';

/// Read-only view of the old Hive `QuestionModel` (typeId 0).
///
/// Only used by the one-time migration to read bookmarks (`isFlagged`) out
/// of the legacy `questions_box`. Questions themselves now come from the
/// bundled JSON bank and are no longer stored in Hive.
class LegacyQuestionModel {
  final String id;
  final String certificationType;
  final bool isFlagged;

  const LegacyQuestionModel({
    required this.id,
    required this.certificationType,
    required this.isFlagged,
  });
}

/// Hand-written adapter matching the field numbers of the old generated
/// `QuestionModelAdapter`. Fields that the migration does not need are read
/// and discarded.
class LegacyQuestionModelAdapter extends TypeAdapter<LegacyQuestionModel> {
  @override
  final int typeId = 0;

  @override
  LegacyQuestionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LegacyQuestionModel(
      id: fields[0] as String,
      certificationType: (fields[5] as String?) ?? '',
      isFlagged: (fields[7] as bool?) ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, LegacyQuestionModel obj) {
    throw UnsupportedError('Legacy questions are read-only');
  }
}
