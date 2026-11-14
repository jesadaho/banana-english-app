// This is a generated file - do not edit.
//
// Generated from google/cloud/texttospeech/v1/cloud_tts.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class SsmlVoiceGender extends $pb.ProtobufEnum {
  static const SsmlVoiceGender SSML_VOICE_GENDER_UNSPECIFIED =
      SsmlVoiceGender._(
          0, _omitEnumNames ? '' : 'SSML_VOICE_GENDER_UNSPECIFIED');
  static const SsmlVoiceGender MALE =
      SsmlVoiceGender._(1, _omitEnumNames ? '' : 'MALE');
  static const SsmlVoiceGender FEMALE =
      SsmlVoiceGender._(2, _omitEnumNames ? '' : 'FEMALE');
  static const SsmlVoiceGender NEUTRAL =
      SsmlVoiceGender._(3, _omitEnumNames ? '' : 'NEUTRAL');

  static const $core.List<SsmlVoiceGender> values = <SsmlVoiceGender>[
    SSML_VOICE_GENDER_UNSPECIFIED,
    MALE,
    FEMALE,
    NEUTRAL,
  ];

  static final $core.List<SsmlVoiceGender?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static SsmlVoiceGender? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SsmlVoiceGender._(super.value, super.name);
}

class AudioEncoding extends $pb.ProtobufEnum {
  static const AudioEncoding AUDIO_ENCODING_UNSPECIFIED =
      AudioEncoding._(0, _omitEnumNames ? '' : 'AUDIO_ENCODING_UNSPECIFIED');
  static const AudioEncoding LINEAR16 =
      AudioEncoding._(1, _omitEnumNames ? '' : 'LINEAR16');
  static const AudioEncoding MP3 =
      AudioEncoding._(2, _omitEnumNames ? '' : 'MP3');
  static const AudioEncoding OGG_OPUS =
      AudioEncoding._(3, _omitEnumNames ? '' : 'OGG_OPUS');
  static const AudioEncoding MULAW =
      AudioEncoding._(5, _omitEnumNames ? '' : 'MULAW');
  static const AudioEncoding ALAW =
      AudioEncoding._(6, _omitEnumNames ? '' : 'ALAW');
  static const AudioEncoding PCM =
      AudioEncoding._(7, _omitEnumNames ? '' : 'PCM');
  static const AudioEncoding M4A =
      AudioEncoding._(8, _omitEnumNames ? '' : 'M4A');

  static const $core.List<AudioEncoding> values = <AudioEncoding>[
    AUDIO_ENCODING_UNSPECIFIED,
    LINEAR16,
    MP3,
    OGG_OPUS,
    MULAW,
    ALAW,
    PCM,
    M4A,
  ];

  static final $core.List<AudioEncoding?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static AudioEncoding? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AudioEncoding._(super.value, super.name);
}

class CustomVoiceParams_ReportedUsage extends $pb.ProtobufEnum {
  static const CustomVoiceParams_ReportedUsage REPORTED_USAGE_UNSPECIFIED =
      CustomVoiceParams_ReportedUsage._(
          0, _omitEnumNames ? '' : 'REPORTED_USAGE_UNSPECIFIED');
  static const CustomVoiceParams_ReportedUsage REALTIME =
      CustomVoiceParams_ReportedUsage._(1, _omitEnumNames ? '' : 'REALTIME');
  static const CustomVoiceParams_ReportedUsage OFFLINE =
      CustomVoiceParams_ReportedUsage._(2, _omitEnumNames ? '' : 'OFFLINE');

  static const $core.List<CustomVoiceParams_ReportedUsage> values =
      <CustomVoiceParams_ReportedUsage>[
    REPORTED_USAGE_UNSPECIFIED,
    REALTIME,
    OFFLINE,
  ];

  static final $core.List<CustomVoiceParams_ReportedUsage?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static CustomVoiceParams_ReportedUsage? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CustomVoiceParams_ReportedUsage._(super.value, super.name);
}

class CustomPronunciationParams_PhoneticEncoding extends $pb.ProtobufEnum {
  static const CustomPronunciationParams_PhoneticEncoding
      PHONETIC_ENCODING_UNSPECIFIED =
      CustomPronunciationParams_PhoneticEncoding._(
          0, _omitEnumNames ? '' : 'PHONETIC_ENCODING_UNSPECIFIED');
  static const CustomPronunciationParams_PhoneticEncoding
      PHONETIC_ENCODING_IPA = CustomPronunciationParams_PhoneticEncoding._(
          1, _omitEnumNames ? '' : 'PHONETIC_ENCODING_IPA');
  static const CustomPronunciationParams_PhoneticEncoding
      PHONETIC_ENCODING_X_SAMPA = CustomPronunciationParams_PhoneticEncoding._(
          2, _omitEnumNames ? '' : 'PHONETIC_ENCODING_X_SAMPA');
  static const CustomPronunciationParams_PhoneticEncoding
      PHONETIC_ENCODING_JAPANESE_YOMIGANA =
      CustomPronunciationParams_PhoneticEncoding._(
          3, _omitEnumNames ? '' : 'PHONETIC_ENCODING_JAPANESE_YOMIGANA');
  static const CustomPronunciationParams_PhoneticEncoding
      PHONETIC_ENCODING_PINYIN = CustomPronunciationParams_PhoneticEncoding._(
          4, _omitEnumNames ? '' : 'PHONETIC_ENCODING_PINYIN');

  static const $core.List<CustomPronunciationParams_PhoneticEncoding> values =
      <CustomPronunciationParams_PhoneticEncoding>[
    PHONETIC_ENCODING_UNSPECIFIED,
    PHONETIC_ENCODING_IPA,
    PHONETIC_ENCODING_X_SAMPA,
    PHONETIC_ENCODING_JAPANESE_YOMIGANA,
    PHONETIC_ENCODING_PINYIN,
  ];

  static final $core.List<CustomPronunciationParams_PhoneticEncoding?>
      _byValue = $pb.ProtobufEnum.$_initByValueList(values, 4);
  static CustomPronunciationParams_PhoneticEncoding? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CustomPronunciationParams_PhoneticEncoding._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
