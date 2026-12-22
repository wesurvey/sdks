class WeSurveyEvent {
  const WeSurveyEvent({required this.type, this.payload = const <String, Object?>{}});

  final String type;
  final Map<String, Object?> payload;

  String? get answerHash => payload['answer_hash'] as String?;

  bool get autoClose {
    final value = payload['auto_close'];
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    return true;
  }

  String? get reason => payload['reason'] as String?;

  String? get errorCode => payload['code'] as String?;

  factory WeSurveyEvent.fromMap(Map<Object?, Object?> map) {
    final payload = map['payload'];
    return WeSurveyEvent(
      type: map['type'] as String? ?? '',
      payload: payload is Map
          ? payload.map((key, value) => MapEntry('$key', value))
          : const <String, Object?>{},
    );
  }
}
