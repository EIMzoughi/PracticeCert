// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exam_config_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ExamConfigModelAdapter extends TypeAdapter<ExamConfigModel> {
  @override
  final int typeId = 3;

  @override
  ExamConfigModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ExamConfigModel(
      certificationType: fields[0] as String,
      examMode: fields[1] as String,
      questionCount: fields[2] as int,
      timeLimitMinutes: fields[3] as int?,
      shuffleQuestions: fields[4] as bool,
      shuffleOptions: fields[5] as bool,
      passThreshold: fields[6] as int,
      difficultyFilter: fields[7] as String?,
      tagFilters: (fields[8] as List?)?.cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, ExamConfigModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.certificationType)
      ..writeByte(1)
      ..write(obj.examMode)
      ..writeByte(2)
      ..write(obj.questionCount)
      ..writeByte(3)
      ..write(obj.timeLimitMinutes)
      ..writeByte(4)
      ..write(obj.shuffleQuestions)
      ..writeByte(5)
      ..write(obj.shuffleOptions)
      ..writeByte(6)
      ..write(obj.passThreshold)
      ..writeByte(7)
      ..write(obj.difficultyFilter)
      ..writeByte(8)
      ..write(obj.tagFilters);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExamConfigModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
