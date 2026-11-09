// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exam_attempt_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserAnswerAdapter extends TypeAdapter<UserAnswer> {
  @override
  final int typeId = 2;

  @override
  UserAnswer read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserAnswer(
      questionId: fields[0] as String,
      selectedAnswerIndex: fields[1] as int?,
      selectedKeys: (fields[5] as List?)?.cast<String>(),
      isCorrect: fields[2] as bool,
      wasFlagged: fields[3] as bool,
      answeredAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, UserAnswer obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.questionId)
      ..writeByte(1)
      ..write(obj.selectedAnswerIndex)
      ..writeByte(2)
      ..write(obj.isCorrect)
      ..writeByte(3)
      ..write(obj.wasFlagged)
      ..writeByte(4)
      ..write(obj.answeredAt)
      ..writeByte(5)
      ..write(obj.selectedKeys);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserAnswerAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ExamAttemptModelAdapter extends TypeAdapter<ExamAttemptModel> {
  @override
  final int typeId = 1;

  @override
  ExamAttemptModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ExamAttemptModel(
      id: fields[0] as String,
      startedAt: fields[1] as DateTime,
      completedAt: fields[2] as DateTime?,
      examMode: fields[3] as String,
      certificationType: fields[4] as String,
      totalQuestions: fields[5] as int,
      questionIds: (fields[6] as List).cast<String>(),
      userAnswers: (fields[7] as List).cast<UserAnswer>(),
      timeTakenSeconds: fields[8] as int?,
      timeLimitSeconds: fields[9] as int?,
      passed: fields[10] as bool?,
      passThreshold: fields[11] as int,
    );
  }

  @override
  void write(BinaryWriter writer, ExamAttemptModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.startedAt)
      ..writeByte(2)
      ..write(obj.completedAt)
      ..writeByte(3)
      ..write(obj.examMode)
      ..writeByte(4)
      ..write(obj.certificationType)
      ..writeByte(5)
      ..write(obj.totalQuestions)
      ..writeByte(6)
      ..write(obj.questionIds)
      ..writeByte(7)
      ..write(obj.userAnswers)
      ..writeByte(8)
      ..write(obj.timeTakenSeconds)
      ..writeByte(9)
      ..write(obj.timeLimitSeconds)
      ..writeByte(10)
      ..write(obj.passed)
      ..writeByte(11)
      ..write(obj.passThreshold);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExamAttemptModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
