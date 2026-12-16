/// Strongly-typed key for [SecurePreferenceStore].
/// Never rename a key name after release or existing stored values become unreadable.
final class SecureKey<T> {
  const SecureKey._({
    required this.name,
    required this.typeTag,
    required this.encode,
    required this.decode,
  });

  final String name;
  final String typeTag;
  final String Function(T value) encode;
  final T? Function(String raw) decode;

  /// Storage key includes type tag to prevent reading a value under the wrong type.
  String get storageKey => '$name:$typeTag';

  static SecureKey<String> string(String name) => SecureKey._(
        name: name,
        typeTag: 'string',
        encode: (v) => v,
        decode: (raw) => raw,
      );

  static SecureKey<int> integer(String name) => SecureKey._(
        name: name,
        typeTag: 'int',
        encode: (v) => v.toString(),
        decode: int.tryParse,
      );

  static SecureKey<bool> boolean(String name) => SecureKey._(
        name: name,
        typeTag: 'bool',
        encode: (v) => v ? '1' : '0',
        decode: (raw) => switch (raw) {
          '1' => true,
          '0' => false,
          _ => null,
        },
      );

  static SecureKey<double> number(String name) => SecureKey._(
        name: name,
        typeTag: 'double',
        encode: (v) => v.toString(),
        decode: double.tryParse,
      );
}
