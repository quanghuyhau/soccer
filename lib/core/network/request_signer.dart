/// Signing mode per API call.
sealed class RequestSigning {
  const RequestSigning();

  static const RequestSigning none = _NoSigning();
  static const RequestSigning full = _FullSigning();
  static RequestSigning fields(List<String> names) => _FieldsSigning(names);
}

final class _NoSigning extends RequestSigning {
  const _NoSigning();
}

final class _FullSigning extends RequestSigning {
  const _FullSigning();
}

final class _FieldsSigning extends RequestSigning {
  const _FieldsSigning(this.fieldNames);
  final List<String> fieldNames;
}

final class SignedPayload {
  const SignedPayload({
    required this.signature,
    required this.keyId,
    required this.timestamp,
    required this.nonce,
    this.signedFields = const [],
  });

  final String signature;
  final String keyId;
  final String timestamp;
  final String nonce;
  final List<String> signedFields;
}

class SigningException implements Exception {
  const SigningException();

  @override
  String toString() => 'SigningException';
}

/// Interface for cryptographic request signing (e.g. ECDSA Keystore/Keychain).
/// `core/network` never knows where the private key lives.
abstract interface class RequestSigner {
  Future<SignedPayload> sign({
    required String method,
    required String path,
    required Map<String, dynamic> queryParameters,
    required String? serializedBody,
    required RequestSigning signing,
  });
}
