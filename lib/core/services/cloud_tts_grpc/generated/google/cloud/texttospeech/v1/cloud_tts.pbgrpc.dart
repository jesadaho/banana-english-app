// This is a generated file - do not edit.
//
// Generated from google/cloud/texttospeech/v1/cloud_tts.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'cloud_tts.pb.dart' as $0;

export 'cloud_tts.pb.dart';

@$pb.GrpcServiceName('google.cloud.texttospeech.v1.TextToSpeech')
class TextToSpeechClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  TextToSpeechClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseStream<$0.StreamingSynthesizeResponse> streamingSynthesize(
    $async.Stream<$0.StreamingSynthesizeRequest> request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$streamingSynthesize, request,
        options: options);
  }

  // method descriptors

  static final _$streamingSynthesize = $grpc.ClientMethod<
          $0.StreamingSynthesizeRequest, $0.StreamingSynthesizeResponse>(
      '/google.cloud.texttospeech.v1.TextToSpeech/StreamingSynthesize',
      ($0.StreamingSynthesizeRequest value) => value.writeToBuffer(),
      $0.StreamingSynthesizeResponse.fromBuffer);
}

@$pb.GrpcServiceName('google.cloud.texttospeech.v1.TextToSpeech')
abstract class TextToSpeechServiceBase extends $grpc.Service {
  $core.String get $name => 'google.cloud.texttospeech.v1.TextToSpeech';

  TextToSpeechServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.StreamingSynthesizeRequest,
            $0.StreamingSynthesizeResponse>(
        'StreamingSynthesize',
        streamingSynthesize,
        true,
        true,
        ($core.List<$core.int> value) =>
            $0.StreamingSynthesizeRequest.fromBuffer(value),
        ($0.StreamingSynthesizeResponse value) => value.writeToBuffer()));
  }

  $async.Stream<$0.StreamingSynthesizeResponse> streamingSynthesize(
      $grpc.ServiceCall call,
      $async.Stream<$0.StreamingSynthesizeRequest> request);
}
