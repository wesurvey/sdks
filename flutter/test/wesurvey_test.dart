import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wesurvey/wesurvey.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('cn.wesurvey/sdk');
  const eventChannel = EventChannel('cn.wesurvey/sdk/events');
  final log = <MethodCall>[];
  const codec = StandardMethodCodec();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      log.add(call);
      return null;
    });
  });

  tearDown(() async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'dismissed',
        'payload': <String, Object?>{'reason': 'teardown'},
      }),
      (ByteData? data) {},
    );
    await Future<void>.delayed(Duration.zero);
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(eventChannel.name, null);
  });

  test('present forwards url and fullScreen', () async {
    final session = await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      configuration: const WeSurveyConfiguration(
        presentationMode: WeSurveyPresentationMode.fullScreen,
      ),
    );
    expect(log.single.method, 'present');
    final args = log.single.arguments as Map;
    expect(args['url'], 'https://example.com/s2/1/abcd/');
    expect(args['presentationMode'], 'fullScreen');
    await session.dismiss();
  });

  test('configuration defaults to halfSheet', () {
    expect(const WeSurveyConfiguration().toMap()['presentationMode'], 'halfSheet');
  });

  test('present forwards dismissOnBackdrop', () async {
    final session = await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      configuration: const WeSurveyConfiguration(dismissOnBackdrop: false),
    );
    final args = log.single.arguments as Map;
    expect(args['dismissOnBackdrop'], false);
    await session.dismiss();
  });

  test('native dismissed event releases session and cancels subscription', () async {
    var cancelled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('cn.wesurvey/sdk/events'),
      (MethodCall call) async {
        if (call.method == 'cancel') {
          cancelled = true;
        }
        return null;
      },
    );

    final received = <WeSurveyEvent>[];
    final session = await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      onEvent: received.add,
    );
    expect(session.isPresented, true);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'dismissed',
        'payload': <String, Object?>{'reason': 'user'},
      }),
      (ByteData? data) {},
    );
    await Future<void>.delayed(Duration.zero);

    expect(received.single.type, 'dismissed');
    expect(session.isPresented, false);
    expect(cancelled, true);

    log.clear();
    await session.dismiss();
    expect(log, isEmpty);
  });

  test('concurrent present failure does not cancel active session events', () async {
    var listenCount = 0;
    var cancelCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('cn.wesurvey/sdk/events'),
      (MethodCall call) async {
        if (call.method == 'listen') {
          listenCount++;
        } else if (call.method == 'cancel') {
          cancelCount++;
        }
        return null;
      },
    );

    var rejectNext = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      log.add(call);
      if (rejectNext && call.method == 'present') {
        throw PlatformException(code: 'already_presented');
      }
      return null;
    });

    final received = <WeSurveyEvent>[];
    final session = await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      onEvent: received.add,
    );
    expect(listenCount, 1);
    expect(cancelCount, 0);

    rejectNext = true;
    await expectLater(
      () => WeSurvey.present(url: 'https://example.com/s2/2/efgh/'),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'already_presented')),
    );
    expect(listenCount, 1);
    expect(cancelCount, 0);
    expect(session.isPresented, true);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'submitted',
        'payload': <String, Object?>{'answer_hash': 'ok'},
      }),
      (ByteData? data) {},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'dismissed',
        'payload': <String, Object?>{'reason': 'user'},
      }),
      (ByteData? data) {},
    );
    await Future<void>.delayed(Duration.zero);

    expect(received.map((e) => e.type).toList(), ['submitted', 'dismissed']);
    expect(session.isPresented, false);
    expect(cancelCount, 1);
  });

  test('throwing onEvent on dismissed still releases session', () async {
    var cancelled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('cn.wesurvey/sdk/events'),
      (MethodCall call) async {
        if (call.method == 'cancel') {
          cancelled = true;
        }
        return null;
      },
    );

    final errors = <Object>[];
    late WeSurveySession session;
    await runZonedGuarded(() async {
      session = await WeSurvey.present(
        url: 'https://example.com/s2/1/abcd/',
        onEvent: (event) {
          if (event.type == 'dismissed') {
            throw StateError('host callback boom');
          }
        },
      );

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        eventChannel.name,
        codec.encodeSuccessEnvelope(<String, Object?>{
          'type': 'dismissed',
          'payload': <String, Object?>{'reason': 'user'},
        }),
        (ByteData? data) {},
      );
      await Future<void>.delayed(Duration.zero);
    }, (error, _) {
      errors.add(error);
    });

    expect(errors.single, isA<StateError>());
    expect(session.isPresented, false);
    expect(cancelled, true);
  });

  test('session.dismiss keeps subscription until async dismissed event arrives', () async {
    var cancelled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('cn.wesurvey/sdk/events'),
      (MethodCall call) async {
        if (call.method == 'cancel') {
          cancelled = true;
        }
        return null;
      },
    );

    final received = <WeSurveyEvent>[];
    final session = await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      onEvent: received.add,
    );

    await session.dismiss();
    expect(session.isPresented, false);
    expect(cancelled, false);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'dismissed',
        'payload': <String, Object?>{'reason': 'host'},
      }),
      (ByteData? data) {},
    );
    await Future<void>.delayed(Duration.zero);

    expect(received.single.type, 'dismissed');
    expect(received.single.payload['reason'], 'host');
    expect(cancelled, true);
  });

  test('re-entrant present inside dismissed handler keeps event subscription alive', () async {
    var listenCount = 0;
    var cancelCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('cn.wesurvey/sdk/events'),
      (MethodCall call) async {
        if (call.method == 'listen') {
          listenCount++;
        } else if (call.method == 'cancel') {
          cancelCount++;
        }
        return null;
      },
    );

    final secondEvents = <WeSurveyEvent>[];
    Future<WeSurveySession>? secondPresent;
    await WeSurvey.present(
      url: 'https://example.com/s2/1/abcd/',
      onEvent: (event) {
        if (event.type == 'dismissed') {
          secondPresent = WeSurvey.present(
            url: 'https://example.com/s2/2/efgh/',
            onEvent: secondEvents.add,
          );
        }
      },
    );

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'dismissed',
        'payload': <String, Object?>{'reason': 'user'},
      }),
      (ByteData? data) {},
    );
    final second = await secondPresent!;
    expect(second.isPresented, true);
    expect(listenCount, 1);
    expect(cancelCount, 0);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      eventChannel.name,
      codec.encodeSuccessEnvelope(<String, Object?>{
        'type': 'loaded',
        'payload': <String, Object?>{},
      }),
      (ByteData? data) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(secondEvents.single.type, 'loaded');
  });

  test('event exposes typed helpers and handles numeric auto_close safely', () {
    final submittedFalse = WeSurveyEvent.fromMap(<Object?, Object?>{
      'type': 'submitted',
      'payload': <Object?, Object?>{'answer_hash': 'h1', 'auto_close': 0},
    });
    expect(submittedFalse.answerHash, 'h1');
    expect(submittedFalse.autoClose, false);

    final submittedTrue = WeSurveyEvent.fromMap(<Object?, Object?>{
      'type': 'submitted',
      'payload': <Object?, Object?>{'auto_close': 1},
    });
    expect(submittedTrue.autoClose, true);

    final dismissed = WeSurveyEvent.fromMap(<Object?, Object?>{
      'type': 'dismissed',
      'payload': <Object?, Object?>{'reason': 'user'},
    });
    expect(dismissed.reason, 'user');

    final failed = WeSurveyEvent.fromMap(<Object?, Object?>{
      'type': 'failed',
      'payload': <Object?, Object?>{'code': 'load_failed'},
    });
    expect(failed.errorCode, 'load_failed');
  });
}
