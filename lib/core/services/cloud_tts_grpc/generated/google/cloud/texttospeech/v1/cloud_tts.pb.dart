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

import 'cloud_tts.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'cloud_tts.pbenum.dart';

class VoiceCloneParams extends $pb.GeneratedMessage {
  factory VoiceCloneParams({
    $core.String? voiceCloningKey,
  }) {
    final result = create();
    if (voiceCloningKey != null) result.voiceCloningKey = voiceCloningKey;
    return result;
  }

  VoiceCloneParams._();

  factory VoiceCloneParams.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory VoiceCloneParams.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VoiceCloneParams',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'voiceCloningKey')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceCloneParams clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceCloneParams copyWith(void Function(VoiceCloneParams) updates) =>
      super.copyWith((message) => updates(message as VoiceCloneParams))
          as VoiceCloneParams;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static VoiceCloneParams create() => VoiceCloneParams._();
  @$core.override
  VoiceCloneParams createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static VoiceCloneParams getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VoiceCloneParams>(create);
  static VoiceCloneParams? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get voiceCloningKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set voiceCloningKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVoiceCloningKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearVoiceCloningKey() => $_clearField(1);
}

class CustomVoiceParams extends $pb.GeneratedMessage {
  factory CustomVoiceParams({
    $core.String? model,
    @$core.Deprecated('This field is deprecated.')
    CustomVoiceParams_ReportedUsage? reportedUsage,
  }) {
    final result = create();
    if (model != null) result.model = model;
    if (reportedUsage != null) result.reportedUsage = reportedUsage;
    return result;
  }

  CustomVoiceParams._();

  factory CustomVoiceParams.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CustomVoiceParams.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CustomVoiceParams',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'model')
    ..aE<CustomVoiceParams_ReportedUsage>(
        3, _omitFieldNames ? '' : 'reportedUsage',
        enumValues: CustomVoiceParams_ReportedUsage.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomVoiceParams clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomVoiceParams copyWith(void Function(CustomVoiceParams) updates) =>
      super.copyWith((message) => updates(message as CustomVoiceParams))
          as CustomVoiceParams;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CustomVoiceParams create() => CustomVoiceParams._();
  @$core.override
  CustomVoiceParams createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CustomVoiceParams getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CustomVoiceParams>(create);
  static CustomVoiceParams? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get model => $_getSZ(0);
  @$pb.TagNumber(1)
  set model($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasModel() => $_has(0);
  @$pb.TagNumber(1)
  void clearModel() => $_clearField(1);

  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(3)
  CustomVoiceParams_ReportedUsage get reportedUsage => $_getN(1);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(3)
  set reportedUsage(CustomVoiceParams_ReportedUsage value) =>
      $_setField(3, value);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(3)
  $core.bool hasReportedUsage() => $_has(1);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(3)
  void clearReportedUsage() => $_clearField(3);
}

class MultispeakerPrebuiltVoice extends $pb.GeneratedMessage {
  factory MultispeakerPrebuiltVoice({
    $core.String? speakerAlias,
    $core.String? speakerId,
  }) {
    final result = create();
    if (speakerAlias != null) result.speakerAlias = speakerAlias;
    if (speakerId != null) result.speakerId = speakerId;
    return result;
  }

  MultispeakerPrebuiltVoice._();

  factory MultispeakerPrebuiltVoice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory MultispeakerPrebuiltVoice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultispeakerPrebuiltVoice',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'speakerAlias')
    ..aOS(2, _omitFieldNames ? '' : 'speakerId')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultispeakerPrebuiltVoice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultispeakerPrebuiltVoice copyWith(
          void Function(MultispeakerPrebuiltVoice) updates) =>
      super.copyWith((message) => updates(message as MultispeakerPrebuiltVoice))
          as MultispeakerPrebuiltVoice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MultispeakerPrebuiltVoice create() => MultispeakerPrebuiltVoice._();
  @$core.override
  MultispeakerPrebuiltVoice createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MultispeakerPrebuiltVoice getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MultispeakerPrebuiltVoice>(create);
  static MultispeakerPrebuiltVoice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get speakerAlias => $_getSZ(0);
  @$pb.TagNumber(1)
  set speakerAlias($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSpeakerAlias() => $_has(0);
  @$pb.TagNumber(1)
  void clearSpeakerAlias() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get speakerId => $_getSZ(1);
  @$pb.TagNumber(2)
  set speakerId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSpeakerId() => $_has(1);
  @$pb.TagNumber(2)
  void clearSpeakerId() => $_clearField(2);
}

class MultiSpeakerVoiceConfig extends $pb.GeneratedMessage {
  factory MultiSpeakerVoiceConfig({
    $core.Iterable<MultispeakerPrebuiltVoice>? speakerVoiceConfigs,
  }) {
    final result = create();
    if (speakerVoiceConfigs != null)
      result.speakerVoiceConfigs.addAll(speakerVoiceConfigs);
    return result;
  }

  MultiSpeakerVoiceConfig._();

  factory MultiSpeakerVoiceConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory MultiSpeakerVoiceConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultiSpeakerVoiceConfig',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..pPM<MultispeakerPrebuiltVoice>(
        2, _omitFieldNames ? '' : 'speakerVoiceConfigs',
        subBuilder: MultispeakerPrebuiltVoice.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerVoiceConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerVoiceConfig copyWith(
          void Function(MultiSpeakerVoiceConfig) updates) =>
      super.copyWith((message) => updates(message as MultiSpeakerVoiceConfig))
          as MultiSpeakerVoiceConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MultiSpeakerVoiceConfig create() => MultiSpeakerVoiceConfig._();
  @$core.override
  MultiSpeakerVoiceConfig createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MultiSpeakerVoiceConfig getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MultiSpeakerVoiceConfig>(create);
  static MultiSpeakerVoiceConfig? _defaultInstance;

  @$pb.TagNumber(2)
  $pb.PbList<MultispeakerPrebuiltVoice> get speakerVoiceConfigs => $_getList(0);
}

class VoiceSelectionParams extends $pb.GeneratedMessage {
  factory VoiceSelectionParams({
    $core.String? languageCode,
    $core.String? name,
    SsmlVoiceGender? ssmlGender,
    CustomVoiceParams? customVoice,
    VoiceCloneParams? voiceClone,
    $core.String? modelName,
    MultiSpeakerVoiceConfig? multiSpeakerVoiceConfig,
  }) {
    final result = create();
    if (languageCode != null) result.languageCode = languageCode;
    if (name != null) result.name = name;
    if (ssmlGender != null) result.ssmlGender = ssmlGender;
    if (customVoice != null) result.customVoice = customVoice;
    if (voiceClone != null) result.voiceClone = voiceClone;
    if (modelName != null) result.modelName = modelName;
    if (multiSpeakerVoiceConfig != null)
      result.multiSpeakerVoiceConfig = multiSpeakerVoiceConfig;
    return result;
  }

  VoiceSelectionParams._();

  factory VoiceSelectionParams.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory VoiceSelectionParams.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'VoiceSelectionParams',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'languageCode')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aE<SsmlVoiceGender>(3, _omitFieldNames ? '' : 'ssmlGender',
        enumValues: SsmlVoiceGender.values)
    ..aOM<CustomVoiceParams>(4, _omitFieldNames ? '' : 'customVoice',
        subBuilder: CustomVoiceParams.create)
    ..aOM<VoiceCloneParams>(5, _omitFieldNames ? '' : 'voiceClone',
        subBuilder: VoiceCloneParams.create)
    ..aOS(6, _omitFieldNames ? '' : 'modelName')
    ..aOM<MultiSpeakerVoiceConfig>(
        7, _omitFieldNames ? '' : 'multiSpeakerVoiceConfig',
        subBuilder: MultiSpeakerVoiceConfig.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceSelectionParams clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  VoiceSelectionParams copyWith(void Function(VoiceSelectionParams) updates) =>
      super.copyWith((message) => updates(message as VoiceSelectionParams))
          as VoiceSelectionParams;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static VoiceSelectionParams create() => VoiceSelectionParams._();
  @$core.override
  VoiceSelectionParams createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static VoiceSelectionParams getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<VoiceSelectionParams>(create);
  static VoiceSelectionParams? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get languageCode => $_getSZ(0);
  @$pb.TagNumber(1)
  set languageCode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLanguageCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearLanguageCode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  SsmlVoiceGender get ssmlGender => $_getN(2);
  @$pb.TagNumber(3)
  set ssmlGender(SsmlVoiceGender value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasSsmlGender() => $_has(2);
  @$pb.TagNumber(3)
  void clearSsmlGender() => $_clearField(3);

  @$pb.TagNumber(4)
  CustomVoiceParams get customVoice => $_getN(3);
  @$pb.TagNumber(4)
  set customVoice(CustomVoiceParams value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasCustomVoice() => $_has(3);
  @$pb.TagNumber(4)
  void clearCustomVoice() => $_clearField(4);
  @$pb.TagNumber(4)
  CustomVoiceParams ensureCustomVoice() => $_ensure(3);

  @$pb.TagNumber(5)
  VoiceCloneParams get voiceClone => $_getN(4);
  @$pb.TagNumber(5)
  set voiceClone(VoiceCloneParams value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasVoiceClone() => $_has(4);
  @$pb.TagNumber(5)
  void clearVoiceClone() => $_clearField(5);
  @$pb.TagNumber(5)
  VoiceCloneParams ensureVoiceClone() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.String get modelName => $_getSZ(5);
  @$pb.TagNumber(6)
  set modelName($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasModelName() => $_has(5);
  @$pb.TagNumber(6)
  void clearModelName() => $_clearField(6);

  @$pb.TagNumber(7)
  MultiSpeakerVoiceConfig get multiSpeakerVoiceConfig => $_getN(6);
  @$pb.TagNumber(7)
  set multiSpeakerVoiceConfig(MultiSpeakerVoiceConfig value) =>
      $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasMultiSpeakerVoiceConfig() => $_has(6);
  @$pb.TagNumber(7)
  void clearMultiSpeakerVoiceConfig() => $_clearField(7);
  @$pb.TagNumber(7)
  MultiSpeakerVoiceConfig ensureMultiSpeakerVoiceConfig() => $_ensure(6);
}

class StreamingAudioConfig extends $pb.GeneratedMessage {
  factory StreamingAudioConfig({
    AudioEncoding? audioEncoding,
    $core.int? sampleRateHertz,
    $core.double? speakingRate,
  }) {
    final result = create();
    if (audioEncoding != null) result.audioEncoding = audioEncoding;
    if (sampleRateHertz != null) result.sampleRateHertz = sampleRateHertz;
    if (speakingRate != null) result.speakingRate = speakingRate;
    return result;
  }

  StreamingAudioConfig._();

  factory StreamingAudioConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StreamingAudioConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamingAudioConfig',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aE<AudioEncoding>(1, _omitFieldNames ? '' : 'audioEncoding',
        enumValues: AudioEncoding.values)
    ..aI(2, _omitFieldNames ? '' : 'sampleRateHertz')
    ..aD(3, _omitFieldNames ? '' : 'speakingRate')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingAudioConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingAudioConfig copyWith(void Function(StreamingAudioConfig) updates) =>
      super.copyWith((message) => updates(message as StreamingAudioConfig))
          as StreamingAudioConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StreamingAudioConfig create() => StreamingAudioConfig._();
  @$core.override
  StreamingAudioConfig createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static StreamingAudioConfig getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamingAudioConfig>(create);
  static StreamingAudioConfig? _defaultInstance;

  @$pb.TagNumber(1)
  AudioEncoding get audioEncoding => $_getN(0);
  @$pb.TagNumber(1)
  set audioEncoding(AudioEncoding value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasAudioEncoding() => $_has(0);
  @$pb.TagNumber(1)
  void clearAudioEncoding() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get sampleRateHertz => $_getIZ(1);
  @$pb.TagNumber(2)
  set sampleRateHertz($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSampleRateHertz() => $_has(1);
  @$pb.TagNumber(2)
  void clearSampleRateHertz() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.double get speakingRate => $_getN(2);
  @$pb.TagNumber(3)
  set speakingRate($core.double value) => $_setDouble(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSpeakingRate() => $_has(2);
  @$pb.TagNumber(3)
  void clearSpeakingRate() => $_clearField(3);
}

class CustomPronunciationParams extends $pb.GeneratedMessage {
  factory CustomPronunciationParams({
    $core.String? phrase,
    CustomPronunciationParams_PhoneticEncoding? phoneticEncoding,
    $core.String? pronunciation,
  }) {
    final result = create();
    if (phrase != null) result.phrase = phrase;
    if (phoneticEncoding != null) result.phoneticEncoding = phoneticEncoding;
    if (pronunciation != null) result.pronunciation = pronunciation;
    return result;
  }

  CustomPronunciationParams._();

  factory CustomPronunciationParams.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CustomPronunciationParams.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CustomPronunciationParams',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'phrase')
    ..aE<CustomPronunciationParams_PhoneticEncoding>(
        2, _omitFieldNames ? '' : 'phoneticEncoding',
        enumValues: CustomPronunciationParams_PhoneticEncoding.values)
    ..aOS(3, _omitFieldNames ? '' : 'pronunciation')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomPronunciationParams clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomPronunciationParams copyWith(
          void Function(CustomPronunciationParams) updates) =>
      super.copyWith((message) => updates(message as CustomPronunciationParams))
          as CustomPronunciationParams;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CustomPronunciationParams create() => CustomPronunciationParams._();
  @$core.override
  CustomPronunciationParams createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CustomPronunciationParams getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CustomPronunciationParams>(create);
  static CustomPronunciationParams? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get phrase => $_getSZ(0);
  @$pb.TagNumber(1)
  set phrase($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPhrase() => $_has(0);
  @$pb.TagNumber(1)
  void clearPhrase() => $_clearField(1);

  @$pb.TagNumber(2)
  CustomPronunciationParams_PhoneticEncoding get phoneticEncoding => $_getN(1);
  @$pb.TagNumber(2)
  set phoneticEncoding(CustomPronunciationParams_PhoneticEncoding value) =>
      $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasPhoneticEncoding() => $_has(1);
  @$pb.TagNumber(2)
  void clearPhoneticEncoding() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get pronunciation => $_getSZ(2);
  @$pb.TagNumber(3)
  set pronunciation($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPronunciation() => $_has(2);
  @$pb.TagNumber(3)
  void clearPronunciation() => $_clearField(3);
}

class CustomPronunciations extends $pb.GeneratedMessage {
  factory CustomPronunciations({
    $core.Iterable<CustomPronunciationParams>? pronunciations,
  }) {
    final result = create();
    if (pronunciations != null) result.pronunciations.addAll(pronunciations);
    return result;
  }

  CustomPronunciations._();

  factory CustomPronunciations.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CustomPronunciations.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CustomPronunciations',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..pPM<CustomPronunciationParams>(1, _omitFieldNames ? '' : 'pronunciations',
        subBuilder: CustomPronunciationParams.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomPronunciations clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CustomPronunciations copyWith(void Function(CustomPronunciations) updates) =>
      super.copyWith((message) => updates(message as CustomPronunciations))
          as CustomPronunciations;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CustomPronunciations create() => CustomPronunciations._();
  @$core.override
  CustomPronunciations createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static CustomPronunciations getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CustomPronunciations>(create);
  static CustomPronunciations? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<CustomPronunciationParams> get pronunciations => $_getList(0);
}

class AdvancedVoiceOptions extends $pb.GeneratedMessage {
  factory AdvancedVoiceOptions({
    $core.bool? lowLatencyJourneySynthesis,
    $core.bool? enableTextnorm,
    @$core.Deprecated('This field is deprecated.')
    $core.bool? relaxSafetyFilters,
  }) {
    final result = create();
    if (lowLatencyJourneySynthesis != null)
      result.lowLatencyJourneySynthesis = lowLatencyJourneySynthesis;
    if (enableTextnorm != null) result.enableTextnorm = enableTextnorm;
    if (relaxSafetyFilters != null)
      result.relaxSafetyFilters = relaxSafetyFilters;
    return result;
  }

  AdvancedVoiceOptions._();

  factory AdvancedVoiceOptions.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AdvancedVoiceOptions.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdvancedVoiceOptions',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'lowLatencyJourneySynthesis')
    ..aOB(2, _omitFieldNames ? '' : 'enableTextnorm')
    ..aOB(8, _omitFieldNames ? '' : 'relaxSafetyFilters')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdvancedVoiceOptions clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdvancedVoiceOptions copyWith(void Function(AdvancedVoiceOptions) updates) =>
      super.copyWith((message) => updates(message as AdvancedVoiceOptions))
          as AdvancedVoiceOptions;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AdvancedVoiceOptions create() => AdvancedVoiceOptions._();
  @$core.override
  AdvancedVoiceOptions createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static AdvancedVoiceOptions getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdvancedVoiceOptions>(create);
  static AdvancedVoiceOptions? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get lowLatencyJourneySynthesis => $_getBF(0);
  @$pb.TagNumber(1)
  set lowLatencyJourneySynthesis($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLowLatencyJourneySynthesis() => $_has(0);
  @$pb.TagNumber(1)
  void clearLowLatencyJourneySynthesis() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get enableTextnorm => $_getBF(1);
  @$pb.TagNumber(2)
  set enableTextnorm($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEnableTextnorm() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnableTextnorm() => $_clearField(2);

  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(8)
  $core.bool get relaxSafetyFilters => $_getBF(2);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(8)
  set relaxSafetyFilters($core.bool value) => $_setBool(2, value);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(8)
  $core.bool hasRelaxSafetyFilters() => $_has(2);
  @$core.Deprecated('This field is deprecated.')
  @$pb.TagNumber(8)
  void clearRelaxSafetyFilters() => $_clearField(8);
}

class StreamingSynthesizeConfig extends $pb.GeneratedMessage {
  factory StreamingSynthesizeConfig({
    VoiceSelectionParams? voice,
    StreamingAudioConfig? streamingAudioConfig,
    CustomPronunciations? customPronunciations,
    AdvancedVoiceOptions? advancedVoiceOptions,
  }) {
    final result = create();
    if (voice != null) result.voice = voice;
    if (streamingAudioConfig != null)
      result.streamingAudioConfig = streamingAudioConfig;
    if (customPronunciations != null)
      result.customPronunciations = customPronunciations;
    if (advancedVoiceOptions != null)
      result.advancedVoiceOptions = advancedVoiceOptions;
    return result;
  }

  StreamingSynthesizeConfig._();

  factory StreamingSynthesizeConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StreamingSynthesizeConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamingSynthesizeConfig',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOM<VoiceSelectionParams>(1, _omitFieldNames ? '' : 'voice',
        subBuilder: VoiceSelectionParams.create)
    ..aOM<StreamingAudioConfig>(
        4, _omitFieldNames ? '' : 'streamingAudioConfig',
        subBuilder: StreamingAudioConfig.create)
    ..aOM<CustomPronunciations>(
        5, _omitFieldNames ? '' : 'customPronunciations',
        subBuilder: CustomPronunciations.create)
    ..aOM<AdvancedVoiceOptions>(
        7, _omitFieldNames ? '' : 'advancedVoiceOptions',
        subBuilder: AdvancedVoiceOptions.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeConfig copyWith(
          void Function(StreamingSynthesizeConfig) updates) =>
      super.copyWith((message) => updates(message as StreamingSynthesizeConfig))
          as StreamingSynthesizeConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeConfig create() => StreamingSynthesizeConfig._();
  @$core.override
  StreamingSynthesizeConfig createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeConfig getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamingSynthesizeConfig>(create);
  static StreamingSynthesizeConfig? _defaultInstance;

  @$pb.TagNumber(1)
  VoiceSelectionParams get voice => $_getN(0);
  @$pb.TagNumber(1)
  set voice(VoiceSelectionParams value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasVoice() => $_has(0);
  @$pb.TagNumber(1)
  void clearVoice() => $_clearField(1);
  @$pb.TagNumber(1)
  VoiceSelectionParams ensureVoice() => $_ensure(0);

  @$pb.TagNumber(4)
  StreamingAudioConfig get streamingAudioConfig => $_getN(1);
  @$pb.TagNumber(4)
  set streamingAudioConfig(StreamingAudioConfig value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasStreamingAudioConfig() => $_has(1);
  @$pb.TagNumber(4)
  void clearStreamingAudioConfig() => $_clearField(4);
  @$pb.TagNumber(4)
  StreamingAudioConfig ensureStreamingAudioConfig() => $_ensure(1);

  @$pb.TagNumber(5)
  CustomPronunciations get customPronunciations => $_getN(2);
  @$pb.TagNumber(5)
  set customPronunciations(CustomPronunciations value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasCustomPronunciations() => $_has(2);
  @$pb.TagNumber(5)
  void clearCustomPronunciations() => $_clearField(5);
  @$pb.TagNumber(5)
  CustomPronunciations ensureCustomPronunciations() => $_ensure(2);

  @$pb.TagNumber(7)
  AdvancedVoiceOptions get advancedVoiceOptions => $_getN(3);
  @$pb.TagNumber(7)
  set advancedVoiceOptions(AdvancedVoiceOptions value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasAdvancedVoiceOptions() => $_has(3);
  @$pb.TagNumber(7)
  void clearAdvancedVoiceOptions() => $_clearField(7);
  @$pb.TagNumber(7)
  AdvancedVoiceOptions ensureAdvancedVoiceOptions() => $_ensure(3);
}

class MultiSpeakerMarkup_Turn extends $pb.GeneratedMessage {
  factory MultiSpeakerMarkup_Turn({
    $core.String? speaker,
    $core.String? text,
  }) {
    final result = create();
    if (speaker != null) result.speaker = speaker;
    if (text != null) result.text = text;
    return result;
  }

  MultiSpeakerMarkup_Turn._();

  factory MultiSpeakerMarkup_Turn.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory MultiSpeakerMarkup_Turn.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultiSpeakerMarkup.Turn',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'speaker')
    ..aOS(2, _omitFieldNames ? '' : 'text')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerMarkup_Turn clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerMarkup_Turn copyWith(
          void Function(MultiSpeakerMarkup_Turn) updates) =>
      super.copyWith((message) => updates(message as MultiSpeakerMarkup_Turn))
          as MultiSpeakerMarkup_Turn;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MultiSpeakerMarkup_Turn create() => MultiSpeakerMarkup_Turn._();
  @$core.override
  MultiSpeakerMarkup_Turn createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MultiSpeakerMarkup_Turn getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MultiSpeakerMarkup_Turn>(create);
  static MultiSpeakerMarkup_Turn? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get speaker => $_getSZ(0);
  @$pb.TagNumber(1)
  set speaker($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasSpeaker() => $_has(0);
  @$pb.TagNumber(1)
  void clearSpeaker() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get text => $_getSZ(1);
  @$pb.TagNumber(2)
  set text($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasText() => $_has(1);
  @$pb.TagNumber(2)
  void clearText() => $_clearField(2);
}

class MultiSpeakerMarkup extends $pb.GeneratedMessage {
  factory MultiSpeakerMarkup({
    $core.Iterable<MultiSpeakerMarkup_Turn>? turns,
  }) {
    final result = create();
    if (turns != null) result.turns.addAll(turns);
    return result;
  }

  MultiSpeakerMarkup._();

  factory MultiSpeakerMarkup.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory MultiSpeakerMarkup.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultiSpeakerMarkup',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..pPM<MultiSpeakerMarkup_Turn>(1, _omitFieldNames ? '' : 'turns',
        subBuilder: MultiSpeakerMarkup_Turn.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerMarkup clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiSpeakerMarkup copyWith(void Function(MultiSpeakerMarkup) updates) =>
      super.copyWith((message) => updates(message as MultiSpeakerMarkup))
          as MultiSpeakerMarkup;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static MultiSpeakerMarkup create() => MultiSpeakerMarkup._();
  @$core.override
  MultiSpeakerMarkup createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static MultiSpeakerMarkup getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<MultiSpeakerMarkup>(create);
  static MultiSpeakerMarkup? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<MultiSpeakerMarkup_Turn> get turns => $_getList(0);
}

enum StreamingSynthesisInput_InputSource {
  text,
  markup,
  multiSpeakerMarkup,
  notSet
}

class StreamingSynthesisInput extends $pb.GeneratedMessage {
  factory StreamingSynthesisInput({
    $core.String? text,
    $core.String? markup,
    $core.String? prompt,
    MultiSpeakerMarkup? multiSpeakerMarkup,
  }) {
    final result = create();
    if (text != null) result.text = text;
    if (markup != null) result.markup = markup;
    if (prompt != null) result.prompt = prompt;
    if (multiSpeakerMarkup != null)
      result.multiSpeakerMarkup = multiSpeakerMarkup;
    return result;
  }

  StreamingSynthesisInput._();

  factory StreamingSynthesisInput.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StreamingSynthesisInput.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, StreamingSynthesisInput_InputSource>
      _StreamingSynthesisInput_InputSourceByTag = {
    1: StreamingSynthesisInput_InputSource.text,
    5: StreamingSynthesisInput_InputSource.markup,
    7: StreamingSynthesisInput_InputSource.multiSpeakerMarkup,
    0: StreamingSynthesisInput_InputSource.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamingSynthesisInput',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..oo(0, [1, 5, 7])
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOS(5, _omitFieldNames ? '' : 'markup')
    ..aOS(6, _omitFieldNames ? '' : 'prompt')
    ..aOM<MultiSpeakerMarkup>(7, _omitFieldNames ? '' : 'multiSpeakerMarkup',
        subBuilder: MultiSpeakerMarkup.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesisInput clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesisInput copyWith(
          void Function(StreamingSynthesisInput) updates) =>
      super.copyWith((message) => updates(message as StreamingSynthesisInput))
          as StreamingSynthesisInput;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StreamingSynthesisInput create() => StreamingSynthesisInput._();
  @$core.override
  StreamingSynthesisInput createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static StreamingSynthesisInput getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamingSynthesisInput>(create);
  static StreamingSynthesisInput? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(5)
  @$pb.TagNumber(7)
  StreamingSynthesisInput_InputSource whichInputSource() =>
      _StreamingSynthesisInput_InputSourceByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(5)
  @$pb.TagNumber(7)
  void clearInputSource() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(5)
  $core.String get markup => $_getSZ(1);
  @$pb.TagNumber(5)
  set markup($core.String value) => $_setString(1, value);
  @$pb.TagNumber(5)
  $core.bool hasMarkup() => $_has(1);
  @$pb.TagNumber(5)
  void clearMarkup() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get prompt => $_getSZ(2);
  @$pb.TagNumber(6)
  set prompt($core.String value) => $_setString(2, value);
  @$pb.TagNumber(6)
  $core.bool hasPrompt() => $_has(2);
  @$pb.TagNumber(6)
  void clearPrompt() => $_clearField(6);

  @$pb.TagNumber(7)
  MultiSpeakerMarkup get multiSpeakerMarkup => $_getN(3);
  @$pb.TagNumber(7)
  set multiSpeakerMarkup(MultiSpeakerMarkup value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasMultiSpeakerMarkup() => $_has(3);
  @$pb.TagNumber(7)
  void clearMultiSpeakerMarkup() => $_clearField(7);
  @$pb.TagNumber(7)
  MultiSpeakerMarkup ensureMultiSpeakerMarkup() => $_ensure(3);
}

enum StreamingSynthesizeRequest_StreamingRequest {
  streamingConfig,
  input,
  notSet
}

class StreamingSynthesizeRequest extends $pb.GeneratedMessage {
  factory StreamingSynthesizeRequest({
    StreamingSynthesizeConfig? streamingConfig,
    StreamingSynthesisInput? input,
  }) {
    final result = create();
    if (streamingConfig != null) result.streamingConfig = streamingConfig;
    if (input != null) result.input = input;
    return result;
  }

  StreamingSynthesizeRequest._();

  factory StreamingSynthesizeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StreamingSynthesizeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static const $core.Map<$core.int, StreamingSynthesizeRequest_StreamingRequest>
      _StreamingSynthesizeRequest_StreamingRequestByTag = {
    1: StreamingSynthesizeRequest_StreamingRequest.streamingConfig,
    2: StreamingSynthesizeRequest_StreamingRequest.input,
    0: StreamingSynthesizeRequest_StreamingRequest.notSet
  };
  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamingSynthesizeRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..oo(0, [1, 2])
    ..aOM<StreamingSynthesizeConfig>(
        1, _omitFieldNames ? '' : 'streamingConfig',
        subBuilder: StreamingSynthesizeConfig.create)
    ..aOM<StreamingSynthesisInput>(2, _omitFieldNames ? '' : 'input',
        subBuilder: StreamingSynthesisInput.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeRequest copyWith(
          void Function(StreamingSynthesizeRequest) updates) =>
      super.copyWith(
              (message) => updates(message as StreamingSynthesizeRequest))
          as StreamingSynthesizeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeRequest create() => StreamingSynthesizeRequest._();
  @$core.override
  StreamingSynthesizeRequest createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamingSynthesizeRequest>(create);
  static StreamingSynthesizeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  StreamingSynthesizeRequest_StreamingRequest whichStreamingRequest() =>
      _StreamingSynthesizeRequest_StreamingRequestByTag[$_whichOneof(0)]!;
  @$pb.TagNumber(1)
  @$pb.TagNumber(2)
  void clearStreamingRequest() => $_clearField($_whichOneof(0));

  @$pb.TagNumber(1)
  StreamingSynthesizeConfig get streamingConfig => $_getN(0);
  @$pb.TagNumber(1)
  set streamingConfig(StreamingSynthesizeConfig value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStreamingConfig() => $_has(0);
  @$pb.TagNumber(1)
  void clearStreamingConfig() => $_clearField(1);
  @$pb.TagNumber(1)
  StreamingSynthesizeConfig ensureStreamingConfig() => $_ensure(0);

  @$pb.TagNumber(2)
  StreamingSynthesisInput get input => $_getN(1);
  @$pb.TagNumber(2)
  set input(StreamingSynthesisInput value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasInput() => $_has(1);
  @$pb.TagNumber(2)
  void clearInput() => $_clearField(2);
  @$pb.TagNumber(2)
  StreamingSynthesisInput ensureInput() => $_ensure(1);
}

class StreamingSynthesizeResponse extends $pb.GeneratedMessage {
  factory StreamingSynthesizeResponse({
    $core.List<$core.int>? audioContent,
  }) {
    final result = create();
    if (audioContent != null) result.audioContent = audioContent;
    return result;
  }

  StreamingSynthesizeResponse._();

  factory StreamingSynthesizeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StreamingSynthesizeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StreamingSynthesizeResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'google.cloud.texttospeech.v1'),
      createEmptyInstance: create)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'audioContent', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StreamingSynthesizeResponse copyWith(
          void Function(StreamingSynthesizeResponse) updates) =>
      super.copyWith(
              (message) => updates(message as StreamingSynthesizeResponse))
          as StreamingSynthesizeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeResponse create() =>
      StreamingSynthesizeResponse._();
  @$core.override
  StreamingSynthesizeResponse createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static StreamingSynthesizeResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StreamingSynthesizeResponse>(create);
  static StreamingSynthesizeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get audioContent => $_getN(0);
  @$pb.TagNumber(1)
  set audioContent($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAudioContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearAudioContent() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
