// This is a generated file - do not edit.
//
// Generated from google/cloud/texttospeech/v1/cloud_tts.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use ssmlVoiceGenderDescriptor instead')
const SsmlVoiceGender$json = {
  '1': 'SsmlVoiceGender',
  '2': [
    {'1': 'SSML_VOICE_GENDER_UNSPECIFIED', '2': 0},
    {'1': 'MALE', '2': 1},
    {'1': 'FEMALE', '2': 2},
    {'1': 'NEUTRAL', '2': 3},
  ],
};

/// Descriptor for `SsmlVoiceGender`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ssmlVoiceGenderDescriptor = $convert.base64Decode(
    'Cg9Tc21sVm9pY2VHZW5kZXISIQodU1NNTF9WT0lDRV9HRU5ERVJfVU5TUEVDSUZJRUQQABIICg'
    'RNQUxFEAESCgoGRkVNQUxFEAISCwoHTkVVVFJBTBAD');

@$core.Deprecated('Use audioEncodingDescriptor instead')
const AudioEncoding$json = {
  '1': 'AudioEncoding',
  '2': [
    {'1': 'AUDIO_ENCODING_UNSPECIFIED', '2': 0},
    {'1': 'LINEAR16', '2': 1},
    {'1': 'MP3', '2': 2},
    {'1': 'OGG_OPUS', '2': 3},
    {'1': 'MULAW', '2': 5},
    {'1': 'ALAW', '2': 6},
    {'1': 'PCM', '2': 7},
    {'1': 'M4A', '2': 8},
  ],
};

/// Descriptor for `AudioEncoding`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List audioEncodingDescriptor = $convert.base64Decode(
    'Cg1BdWRpb0VuY29kaW5nEh4KGkFVRElPX0VOQ09ESU5HX1VOU1BFQ0lGSUVEEAASDAoITElORU'
    'FSMTYQARIHCgNNUDMQAhIMCghPR0dfT1BVUxADEgkKBU1VTEFXEAUSCAoEQUxBVxAGEgcKA1BD'
    'TRAHEgcKA000QRAI');

@$core.Deprecated('Use voiceCloneParamsDescriptor instead')
const VoiceCloneParams$json = {
  '1': 'VoiceCloneParams',
  '2': [
    {'1': 'voice_cloning_key', '3': 1, '4': 1, '5': 9, '10': 'voiceCloningKey'},
  ],
};

/// Descriptor for `VoiceCloneParams`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List voiceCloneParamsDescriptor = $convert.base64Decode(
    'ChBWb2ljZUNsb25lUGFyYW1zEioKEXZvaWNlX2Nsb25pbmdfa2V5GAEgASgJUg92b2ljZUNsb2'
    '5pbmdLZXk=');

@$core.Deprecated('Use customVoiceParamsDescriptor instead')
const CustomVoiceParams$json = {
  '1': 'CustomVoiceParams',
  '2': [
    {'1': 'model', '3': 1, '4': 1, '5': 9, '10': 'model'},
    {
      '1': 'reported_usage',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.google.cloud.texttospeech.v1.CustomVoiceParams.ReportedUsage',
      '8': {'3': true},
      '10': 'reportedUsage',
    },
  ],
  '4': [CustomVoiceParams_ReportedUsage$json],
};

@$core.Deprecated('Use customVoiceParamsDescriptor instead')
const CustomVoiceParams_ReportedUsage$json = {
  '1': 'ReportedUsage',
  '2': [
    {'1': 'REPORTED_USAGE_UNSPECIFIED', '2': 0},
    {'1': 'REALTIME', '2': 1},
    {'1': 'OFFLINE', '2': 2},
  ],
};

/// Descriptor for `CustomVoiceParams`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List customVoiceParamsDescriptor = $convert.base64Decode(
    'ChFDdXN0b21Wb2ljZVBhcmFtcxIUCgVtb2RlbBgBIAEoCVIFbW9kZWwSaAoOcmVwb3J0ZWRfdX'
    'NhZ2UYAyABKA4yPS5nb29nbGUuY2xvdWQudGV4dHRvc3BlZWNoLnYxLkN1c3RvbVZvaWNlUGFy'
    'YW1zLlJlcG9ydGVkVXNhZ2VCAhgBUg1yZXBvcnRlZFVzYWdlIkoKDVJlcG9ydGVkVXNhZ2USHg'
    'oaUkVQT1JURURfVVNBR0VfVU5TUEVDSUZJRUQQABIMCghSRUFMVElNRRABEgsKB09GRkxJTkUQ'
    'Ag==');

@$core.Deprecated('Use multispeakerPrebuiltVoiceDescriptor instead')
const MultispeakerPrebuiltVoice$json = {
  '1': 'MultispeakerPrebuiltVoice',
  '2': [
    {'1': 'speaker_alias', '3': 1, '4': 1, '5': 9, '10': 'speakerAlias'},
    {'1': 'speaker_id', '3': 2, '4': 1, '5': 9, '10': 'speakerId'},
  ],
};

/// Descriptor for `MultispeakerPrebuiltVoice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List multispeakerPrebuiltVoiceDescriptor =
    $convert.base64Decode(
        'ChlNdWx0aXNwZWFrZXJQcmVidWlsdFZvaWNlEiMKDXNwZWFrZXJfYWxpYXMYASABKAlSDHNwZW'
        'FrZXJBbGlhcxIdCgpzcGVha2VyX2lkGAIgASgJUglzcGVha2VySWQ=');

@$core.Deprecated('Use multiSpeakerVoiceConfigDescriptor instead')
const MultiSpeakerVoiceConfig$json = {
  '1': 'MultiSpeakerVoiceConfig',
  '2': [
    {
      '1': 'speaker_voice_configs',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.MultispeakerPrebuiltVoice',
      '10': 'speakerVoiceConfigs'
    },
  ],
};

/// Descriptor for `MultiSpeakerVoiceConfig`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List multiSpeakerVoiceConfigDescriptor = $convert.base64Decode(
    'ChdNdWx0aVNwZWFrZXJWb2ljZUNvbmZpZxJrChVzcGVha2VyX3ZvaWNlX2NvbmZpZ3MYAiADKA'
    'syNy5nb29nbGUuY2xvdWQudGV4dHRvc3BlZWNoLnYxLk11bHRpc3BlYWtlclByZWJ1aWx0Vm9p'
    'Y2VSE3NwZWFrZXJWb2ljZUNvbmZpZ3M=');

@$core.Deprecated('Use voiceSelectionParamsDescriptor instead')
const VoiceSelectionParams$json = {
  '1': 'VoiceSelectionParams',
  '2': [
    {'1': 'language_code', '3': 1, '4': 1, '5': 9, '10': 'languageCode'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'ssml_gender',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.google.cloud.texttospeech.v1.SsmlVoiceGender',
      '10': 'ssmlGender'
    },
    {
      '1': 'custom_voice',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.CustomVoiceParams',
      '10': 'customVoice'
    },
    {
      '1': 'voice_clone',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.VoiceCloneParams',
      '10': 'voiceClone'
    },
    {'1': 'model_name', '3': 6, '4': 1, '5': 9, '10': 'modelName'},
    {
      '1': 'multi_speaker_voice_config',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.MultiSpeakerVoiceConfig',
      '10': 'multiSpeakerVoiceConfig'
    },
  ],
};

/// Descriptor for `VoiceSelectionParams`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List voiceSelectionParamsDescriptor = $convert.base64Decode(
    'ChRWb2ljZVNlbGVjdGlvblBhcmFtcxIjCg1sYW5ndWFnZV9jb2RlGAEgASgJUgxsYW5ndWFnZU'
    'NvZGUSEgoEbmFtZRgCIAEoCVIEbmFtZRJOCgtzc21sX2dlbmRlchgDIAEoDjItLmdvb2dsZS5j'
    'bG91ZC50ZXh0dG9zcGVlY2gudjEuU3NtbFZvaWNlR2VuZGVyUgpzc21sR2VuZGVyElIKDGN1c3'
    'RvbV92b2ljZRgEIAEoCzIvLmdvb2dsZS5jbG91ZC50ZXh0dG9zcGVlY2gudjEuQ3VzdG9tVm9p'
    'Y2VQYXJhbXNSC2N1c3RvbVZvaWNlEk8KC3ZvaWNlX2Nsb25lGAUgASgLMi4uZ29vZ2xlLmNsb3'
    'VkLnRleHR0b3NwZWVjaC52MS5Wb2ljZUNsb25lUGFyYW1zUgp2b2ljZUNsb25lEh0KCm1vZGVs'
    'X25hbWUYBiABKAlSCW1vZGVsTmFtZRJyChptdWx0aV9zcGVha2VyX3ZvaWNlX2NvbmZpZxgHIA'
    'EoCzI1Lmdvb2dsZS5jbG91ZC50ZXh0dG9zcGVlY2gudjEuTXVsdGlTcGVha2VyVm9pY2VDb25m'
    'aWdSF211bHRpU3BlYWtlclZvaWNlQ29uZmln');

@$core.Deprecated('Use streamingAudioConfigDescriptor instead')
const StreamingAudioConfig$json = {
  '1': 'StreamingAudioConfig',
  '2': [
    {
      '1': 'audio_encoding',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.google.cloud.texttospeech.v1.AudioEncoding',
      '10': 'audioEncoding'
    },
    {'1': 'sample_rate_hertz', '3': 2, '4': 1, '5': 5, '10': 'sampleRateHertz'},
    {'1': 'speaking_rate', '3': 3, '4': 1, '5': 1, '10': 'speakingRate'},
  ],
};

/// Descriptor for `StreamingAudioConfig`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamingAudioConfigDescriptor = $convert.base64Decode(
    'ChRTdHJlYW1pbmdBdWRpb0NvbmZpZxJSCg5hdWRpb19lbmNvZGluZxgBIAEoDjIrLmdvb2dsZS'
    '5jbG91ZC50ZXh0dG9zcGVlY2gudjEuQXVkaW9FbmNvZGluZ1INYXVkaW9FbmNvZGluZxIqChFz'
    'YW1wbGVfcmF0ZV9oZXJ0ehgCIAEoBVIPc2FtcGxlUmF0ZUhlcnR6EiMKDXNwZWFraW5nX3JhdG'
    'UYAyABKAFSDHNwZWFraW5nUmF0ZQ==');

@$core.Deprecated('Use customPronunciationParamsDescriptor instead')
const CustomPronunciationParams$json = {
  '1': 'CustomPronunciationParams',
  '2': [
    {'1': 'phrase', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'phrase', '17': true},
    {
      '1': 'phonetic_encoding',
      '3': 2,
      '4': 1,
      '5': 14,
      '6':
          '.google.cloud.texttospeech.v1.CustomPronunciationParams.PhoneticEncoding',
      '9': 1,
      '10': 'phoneticEncoding',
      '17': true
    },
    {
      '1': 'pronunciation',
      '3': 3,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'pronunciation',
      '17': true
    },
  ],
  '4': [CustomPronunciationParams_PhoneticEncoding$json],
  '8': [
    {'1': '_phrase'},
    {'1': '_phonetic_encoding'},
    {'1': '_pronunciation'},
  ],
};

@$core.Deprecated('Use customPronunciationParamsDescriptor instead')
const CustomPronunciationParams_PhoneticEncoding$json = {
  '1': 'PhoneticEncoding',
  '2': [
    {'1': 'PHONETIC_ENCODING_UNSPECIFIED', '2': 0},
    {'1': 'PHONETIC_ENCODING_IPA', '2': 1},
    {'1': 'PHONETIC_ENCODING_X_SAMPA', '2': 2},
    {'1': 'PHONETIC_ENCODING_JAPANESE_YOMIGANA', '2': 3},
    {'1': 'PHONETIC_ENCODING_PINYIN', '2': 4},
  ],
};

/// Descriptor for `CustomPronunciationParams`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List customPronunciationParamsDescriptor = $convert.base64Decode(
    'ChlDdXN0b21Qcm9udW5jaWF0aW9uUGFyYW1zEhsKBnBocmFzZRgBIAEoCUgAUgZwaHJhc2WIAQ'
    'ESegoRcGhvbmV0aWNfZW5jb2RpbmcYAiABKA4ySC5nb29nbGUuY2xvdWQudGV4dHRvc3BlZWNo'
    'LnYxLkN1c3RvbVByb251bmNpYXRpb25QYXJhbXMuUGhvbmV0aWNFbmNvZGluZ0gBUhBwaG9uZX'
    'RpY0VuY29kaW5niAEBEikKDXByb251bmNpYXRpb24YAyABKAlIAlINcHJvbnVuY2lhdGlvbogB'
    'ASK2AQoQUGhvbmV0aWNFbmNvZGluZxIhCh1QSE9ORVRJQ19FTkNPRElOR19VTlNQRUNJRklFRB'
    'AAEhkKFVBIT05FVElDX0VOQ09ESU5HX0lQQRABEh0KGVBIT05FVElDX0VOQ09ESU5HX1hfU0FN'
    'UEEQAhInCiNQSE9ORVRJQ19FTkNPRElOR19KQVBBTkVTRV9ZT01JR0FOQRADEhwKGFBIT05FVE'
    'lDX0VOQ09ESU5HX1BJTllJThAEQgkKB19waHJhc2VCFAoSX3Bob25ldGljX2VuY29kaW5nQhAK'
    'Dl9wcm9udW5jaWF0aW9u');

@$core.Deprecated('Use customPronunciationsDescriptor instead')
const CustomPronunciations$json = {
  '1': 'CustomPronunciations',
  '2': [
    {
      '1': 'pronunciations',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.CustomPronunciationParams',
      '10': 'pronunciations'
    },
  ],
};

/// Descriptor for `CustomPronunciations`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List customPronunciationsDescriptor = $convert.base64Decode(
    'ChRDdXN0b21Qcm9udW5jaWF0aW9ucxJfCg5wcm9udW5jaWF0aW9ucxgBIAMoCzI3Lmdvb2dsZS'
    '5jbG91ZC50ZXh0dG9zcGVlY2gudjEuQ3VzdG9tUHJvbnVuY2lhdGlvblBhcmFtc1IOcHJvbnVu'
    'Y2lhdGlvbnM=');

@$core.Deprecated('Use advancedVoiceOptionsDescriptor instead')
const AdvancedVoiceOptions$json = {
  '1': 'AdvancedVoiceOptions',
  '2': [
    {
      '1': 'low_latency_journey_synthesis',
      '3': 1,
      '4': 1,
      '5': 8,
      '9': 0,
      '10': 'lowLatencyJourneySynthesis',
      '17': true
    },
    {
      '1': 'enable_textnorm',
      '3': 2,
      '4': 1,
      '5': 8,
      '9': 1,
      '10': 'enableTextnorm',
      '17': true
    },
    {
      '1': 'relax_safety_filters',
      '3': 8,
      '4': 1,
      '5': 8,
      '8': {'3': true},
      '10': 'relaxSafetyFilters',
    },
  ],
  '8': [
    {'1': '_low_latency_journey_synthesis'},
    {'1': '_enable_textnorm'},
  ],
};

/// Descriptor for `AdvancedVoiceOptions`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List advancedVoiceOptionsDescriptor = $convert.base64Decode(
    'ChRBZHZhbmNlZFZvaWNlT3B0aW9ucxJGCh1sb3dfbGF0ZW5jeV9qb3VybmV5X3N5bnRoZXNpcx'
    'gBIAEoCEgAUhpsb3dMYXRlbmN5Sm91cm5leVN5bnRoZXNpc4gBARIsCg9lbmFibGVfdGV4dG5v'
    'cm0YAiABKAhIAVIOZW5hYmxlVGV4dG5vcm2IAQESNAoUcmVsYXhfc2FmZXR5X2ZpbHRlcnMYCC'
    'ABKAhCAhgBUhJyZWxheFNhZmV0eUZpbHRlcnNCIAoeX2xvd19sYXRlbmN5X2pvdXJuZXlfc3lu'
    'dGhlc2lzQhIKEF9lbmFibGVfdGV4dG5vcm0=');

@$core.Deprecated('Use streamingSynthesizeConfigDescriptor instead')
const StreamingSynthesizeConfig$json = {
  '1': 'StreamingSynthesizeConfig',
  '2': [
    {
      '1': 'voice',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.VoiceSelectionParams',
      '10': 'voice'
    },
    {
      '1': 'streaming_audio_config',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.StreamingAudioConfig',
      '10': 'streamingAudioConfig'
    },
    {
      '1': 'custom_pronunciations',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.CustomPronunciations',
      '10': 'customPronunciations'
    },
    {
      '1': 'advanced_voice_options',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.AdvancedVoiceOptions',
      '9': 0,
      '10': 'advancedVoiceOptions',
      '17': true
    },
  ],
  '8': [
    {'1': '_advanced_voice_options'},
  ],
};

/// Descriptor for `StreamingSynthesizeConfig`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamingSynthesizeConfigDescriptor = $convert.base64Decode(
    'ChlTdHJlYW1pbmdTeW50aGVzaXplQ29uZmlnEkgKBXZvaWNlGAEgASgLMjIuZ29vZ2xlLmNsb3'
    'VkLnRleHR0b3NwZWVjaC52MS5Wb2ljZVNlbGVjdGlvblBhcmFtc1IFdm9pY2USaAoWc3RyZWFt'
    'aW5nX2F1ZGlvX2NvbmZpZxgEIAEoCzIyLmdvb2dsZS5jbG91ZC50ZXh0dG9zcGVlY2gudjEuU3'
    'RyZWFtaW5nQXVkaW9Db25maWdSFHN0cmVhbWluZ0F1ZGlvQ29uZmlnEmcKFWN1c3RvbV9wcm9u'
    'dW5jaWF0aW9ucxgFIAEoCzIyLmdvb2dsZS5jbG91ZC50ZXh0dG9zcGVlY2gudjEuQ3VzdG9tUH'
    'JvbnVuY2lhdGlvbnNSFGN1c3RvbVByb251bmNpYXRpb25zEm0KFmFkdmFuY2VkX3ZvaWNlX29w'
    'dGlvbnMYByABKAsyMi5nb29nbGUuY2xvdWQudGV4dHRvc3BlZWNoLnYxLkFkdmFuY2VkVm9pY2'
    'VPcHRpb25zSABSFGFkdmFuY2VkVm9pY2VPcHRpb25ziAEBQhkKF19hZHZhbmNlZF92b2ljZV9v'
    'cHRpb25z');

@$core.Deprecated('Use multiSpeakerMarkupDescriptor instead')
const MultiSpeakerMarkup$json = {
  '1': 'MultiSpeakerMarkup',
  '2': [
    {
      '1': 'turns',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.MultiSpeakerMarkup.Turn',
      '10': 'turns'
    },
  ],
  '3': [MultiSpeakerMarkup_Turn$json],
};

@$core.Deprecated('Use multiSpeakerMarkupDescriptor instead')
const MultiSpeakerMarkup_Turn$json = {
  '1': 'Turn',
  '2': [
    {'1': 'speaker', '3': 1, '4': 1, '5': 9, '10': 'speaker'},
    {'1': 'text', '3': 2, '4': 1, '5': 9, '10': 'text'},
  ],
};

/// Descriptor for `MultiSpeakerMarkup`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List multiSpeakerMarkupDescriptor = $convert.base64Decode(
    'ChJNdWx0aVNwZWFrZXJNYXJrdXASSwoFdHVybnMYASADKAsyNS5nb29nbGUuY2xvdWQudGV4dH'
    'Rvc3BlZWNoLnYxLk11bHRpU3BlYWtlck1hcmt1cC5UdXJuUgV0dXJucxo0CgRUdXJuEhgKB3Nw'
    'ZWFrZXIYASABKAlSB3NwZWFrZXISEgoEdGV4dBgCIAEoCVIEdGV4dA==');

@$core.Deprecated('Use streamingSynthesisInputDescriptor instead')
const StreamingSynthesisInput$json = {
  '1': 'StreamingSynthesisInput',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '9': 0, '10': 'text'},
    {'1': 'markup', '3': 5, '4': 1, '5': 9, '9': 0, '10': 'markup'},
    {
      '1': 'multi_speaker_markup',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.MultiSpeakerMarkup',
      '9': 0,
      '10': 'multiSpeakerMarkup'
    },
    {'1': 'prompt', '3': 6, '4': 1, '5': 9, '9': 1, '10': 'prompt', '17': true},
  ],
  '8': [
    {'1': 'input_source'},
    {'1': '_prompt'},
  ],
};

/// Descriptor for `StreamingSynthesisInput`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamingSynthesisInputDescriptor = $convert.base64Decode(
    'ChdTdHJlYW1pbmdTeW50aGVzaXNJbnB1dBIUCgR0ZXh0GAEgASgJSABSBHRleHQSGAoGbWFya3'
    'VwGAUgASgJSABSBm1hcmt1cBJkChRtdWx0aV9zcGVha2VyX21hcmt1cBgHIAEoCzIwLmdvb2ds'
    'ZS5jbG91ZC50ZXh0dG9zcGVlY2gudjEuTXVsdGlTcGVha2VyTWFya3VwSABSEm11bHRpU3BlYW'
    'tlck1hcmt1cBIbCgZwcm9tcHQYBiABKAlIAVIGcHJvbXB0iAEBQg4KDGlucHV0X3NvdXJjZUIJ'
    'CgdfcHJvbXB0');

@$core.Deprecated('Use streamingSynthesizeRequestDescriptor instead')
const StreamingSynthesizeRequest$json = {
  '1': 'StreamingSynthesizeRequest',
  '2': [
    {
      '1': 'streaming_config',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.StreamingSynthesizeConfig',
      '9': 0,
      '10': 'streamingConfig'
    },
    {
      '1': 'input',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.google.cloud.texttospeech.v1.StreamingSynthesisInput',
      '9': 0,
      '10': 'input'
    },
  ],
  '8': [
    {'1': 'streaming_request'},
  ],
};

/// Descriptor for `StreamingSynthesizeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamingSynthesizeRequestDescriptor = $convert.base64Decode(
    'ChpTdHJlYW1pbmdTeW50aGVzaXplUmVxdWVzdBJkChBzdHJlYW1pbmdfY29uZmlnGAEgASgLMj'
    'cuZ29vZ2xlLmNsb3VkLnRleHR0b3NwZWVjaC52MS5TdHJlYW1pbmdTeW50aGVzaXplQ29uZmln'
    'SABSD3N0cmVhbWluZ0NvbmZpZxJNCgVpbnB1dBgCIAEoCzI1Lmdvb2dsZS5jbG91ZC50ZXh0dG'
    '9zcGVlY2gudjEuU3RyZWFtaW5nU3ludGhlc2lzSW5wdXRIAFIFaW5wdXRCEwoRc3RyZWFtaW5n'
    'X3JlcXVlc3Q=');

@$core.Deprecated('Use streamingSynthesizeResponseDescriptor instead')
const StreamingSynthesizeResponse$json = {
  '1': 'StreamingSynthesizeResponse',
  '2': [
    {'1': 'audio_content', '3': 1, '4': 1, '5': 12, '10': 'audioContent'},
  ],
};

/// Descriptor for `StreamingSynthesizeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List streamingSynthesizeResponseDescriptor =
    $convert.base64Decode(
        'ChtTdHJlYW1pbmdTeW50aGVzaXplUmVzcG9uc2USIwoNYXVkaW9fY29udGVudBgBIAEoDFIMYX'
        'VkaW9Db250ZW50');
