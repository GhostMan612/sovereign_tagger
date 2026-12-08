// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

enum TagWriteStatus {
  success,
  notWriteable,
  refused,
  partial,
  channelError,
}

class TagWriteResult {
  static const int nativeOk = 0;
  static const int nativeRefused = 1;
  static const int nativePartial = 2;

  final TagWriteStatus status;
  final String detail;

  const TagWriteResult(this.status, [this.detail = '']);

  const TagWriteResult.success() : this(TagWriteStatus.success);

  bool get isSuccess => status == TagWriteStatus.success;

  static TagWriteResult fromNative(dynamic value) {
    if (value is int) {
      switch (value) {
        case nativeOk:
          return const TagWriteResult.success();
        case nativePartial:
          return const TagWriteResult(
            TagWriteStatus.partial,
            'native write committed but one or more fields failed',
          );
        default:
          return const TagWriteResult(
            TagWriteStatus.refused,
            'native write refused the file',
          );
      }
    }
    if (value is bool) {
      return value
          ? const TagWriteResult.success()
          : const TagWriteResult(
              TagWriteStatus.refused,
              'native write refused the file',
            );
    }
    return const TagWriteResult(
      TagWriteStatus.refused,
      'native write returned an unrecognized result',
    );
  }

  static TagWriteResult fromError(Object error) {
    return TagWriteResult(TagWriteStatus.channelError, error.toString());
  }
}
