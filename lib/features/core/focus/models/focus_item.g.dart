// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'focus_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FocusItem _$FocusItemFromJson(Map<String, dynamic> json) => _FocusItem(
  id: json['id'] as String,
  text: json['text'] as String? ?? '',
  done: json['done'] as bool? ?? false,
  estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt(),
  sourceTaskId: json['sourceTaskId'] as String?,
);

Map<String, dynamic> _$FocusItemToJson(_FocusItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'done': instance.done,
      'estimatedMinutes': instance.estimatedMinutes,
      'sourceTaskId': instance.sourceTaskId,
    };
