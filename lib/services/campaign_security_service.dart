import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

class CampaignSecurityService {
  // Algoritmo responsável por gerar e verificar assinaturas.
  static final Ed25519 _signatureAlgorithm = Ed25519();

  // Algoritmo de criptografia simétrica.
  static final AesGcm _encryptionAlgorithm = AesGcm.with256bits();

  // Parâmetros do Argon2id.
  // memory é medido em blocos de 1 KiB.
  static const int _memory = 19 * 1024;
  static const int _iterations = 2;
  static const int _parallelism = 1;
  static const int _hashLength = 32;

  // Gera bytes aleatórios utilizando o gerador seguro do Dart.
  static List<int> _generateRandomBytes(int length) {
    final random = Random.secure();

    return List.generate(
      length,
      (_) => random.nextInt(256),
    );
  }

  // Associa a chave criptografada à campanha correspondente.
  static List<int> _associatedData(String campaignId) {
    return utf8.encode(
      'gurps-companion|campaign-key|$campaignId|v1',
    );
  }

  // Lê um campo textual do arquivo da campanha.
  static String _readString(
    Map<String, dynamic> bundle,
    String field,
  ) {
    final value = bundle[field];

    if (value is! String || value.isEmpty) {
      throw FormatException(
        'Campo inválido no arquivo da campanha: $field',
      );
    }

    return value;
  }

  // Lê um campo numérico do arquivo da campanha.
  static int _readInt(
    Map<String, dynamic> bundle,
    String field,
  ) {
    final value = bundle[field];

    if (value is! int) {
      throw FormatException(
        'Campo inválido no arquivo da campanha: $field',
      );
    }

    return value;
  }

  /// Gera o par de chaves da campanha e protege a chave privada.
  ///
  /// Retorna um Map que poderá ser incluído no JSON da campanha.
  static Future<Map<String, dynamic>> createCampaignKeyBundle({
    required String campaignId,
    required String masterKey,
  }) async {
    if (campaignId.trim().isEmpty) {
      throw ArgumentError('O ID da campanha não pode estar vazio.');
    }

    if (masterKey.length < 12) {
      throw ArgumentError(
        'A Master Key deve possuir pelo menos 12 caracteres.',
      );
    }

    // 1. Gera o par de chaves Ed25519.
    final keyPair = await _signatureAlgorithm.newKeyPair();

    // Cria uma cópia modificável dos bytes da chave privada.
    final privateKeyBytes = List<int>.from(
      await keyPair.extractPrivateKeyBytes(),
    );

    final publicKey = await keyPair.extractPublicKey();

    try {
      // 2. Gera um salt aleatório para o Argon2id.
      final salt = _generateRandomBytes(16);

      // 3. Deriva uma chave de 256 bits a partir da Master Key.
      final keyDerivation = Argon2id(
        memory: _memory,
        iterations: _iterations,
        parallelism: _parallelism,
        hashLength: _hashLength,
      );

      final encryptionKey =
          await keyDerivation.deriveKeyFromPassword(
        password: masterKey,
        nonce: salt,
      );

      // 4. Gera um nonce para o AES-GCM.
      final nonce = _encryptionAlgorithm.newNonce();

      // 5. Criptografa a chave privada.
      final encryptedPrivateKey = await _encryptionAlgorithm.encrypt(
        privateKeyBytes,
        secretKey: encryptionKey,
        nonce: nonce,
        aad: _associatedData(campaignId),
      );

      // 6. Monta os dados que serão armazenados no arquivo.
      return {
        'formatVersion': 1,
        'kdf': 'Argon2id',
        'memory': _memory,
        'iterations': _iterations,
        'parallelism': _parallelism,
        'encryption': 'AES-256-GCM',
        'signature': 'Ed25519',
        'salt': base64Encode(salt),
        'nonce': base64Encode(encryptedPrivateKey.nonce),
        'publicKey': base64Encode(publicKey.bytes),
        'encryptedPrivateKey': base64Encode(
          encryptedPrivateKey.cipherText,
        ),
        'mac': base64Encode(encryptedPrivateKey.mac.bytes),
      };
    } finally {
      // Limpa a cópia local dos dados privados.
      privateKeyBytes.fillRange(0, privateKeyBytes.length, 0);
      keyPair.destroy();
    }
  }

  /// Desbloqueia a chave privada de uma campanha.
  ///
  /// Recebe os dados criptografados e a Master Key.
  /// Retorna o par de chaves pronto para uso.
  static Future<SimpleKeyPair> unlockCampaignPrivateKey({
    required String campaignId,
    required String masterKey,
    required Map<String, dynamic> bundle,
  }) async {
    if (campaignId.trim().isEmpty) {
      throw ArgumentError('O ID da campanha não pode estar vazio.');
    }

    // 1. Verifica a versão e os parâmetros criptográficos.
    if (_readInt(bundle, 'formatVersion') != 1 ||
        _readString(bundle, 'kdf') != 'Argon2id' ||
        _readString(bundle, 'encryption') != 'AES-256-GCM' ||
        _readString(bundle, 'signature') != 'Ed25519' ||
        _readInt(bundle, 'memory') != _memory ||
        _readInt(bundle, 'iterations') != _iterations ||
        _readInt(bundle, 'parallelism') != _parallelism) {
      throw const FormatException(
        'Formato ou parâmetros de segurança incompatíveis.',
      );
    }

    // 2. Recupera os dados armazenados em Base64.
    final salt = base64Decode(_readString(bundle, 'salt'));
    final nonce = base64Decode(_readString(bundle, 'nonce'));
    final publicKeyBytes = base64Decode(
      _readString(bundle, 'publicKey'),
    );
    final encryptedBytes = base64Decode(
      _readString(bundle, 'encryptedPrivateKey'),
    );
    final macBytes = base64Decode(_readString(bundle, 'mac'));

    if (salt.length != 16 ||
        nonce.length != 12 ||
        publicKeyBytes.length != 32 ||
        macBytes.length != 16) {
      throw const FormatException(
        'Dados criptográficos com tamanho inválido.',
      );
    }

    // 3. Recalcula a chave de criptografia usando a Master Key.
    final keyDerivation = Argon2id(
      memory: _memory,
      iterations: _iterations,
      parallelism: _parallelism,
      hashLength: _hashLength,
    );

    final encryptionKey =
        await keyDerivation.deriveKeyFromPassword(
      password: masterKey,
      nonce: salt,
    );

    // 4. Tenta descriptografar a chave privada.
    late final List<int> privateKeyBytes;

    try {
      final secretBox = SecretBox(
        encryptedBytes,
        nonce: nonce,
        mac: Mac(macBytes),
      );

      // Cria uma cópia modificável dos bytes descriptografados.
      privateKeyBytes = List<int>.from(
        await _encryptionAlgorithm.decrypt(
          secretBox,
          secretKey: encryptionKey,
          aad: _associatedData(campaignId),
        ),
      );
    } catch (_) {
      throw const FormatException(
        'Master Key incorreta ou arquivo da campanha inválido.',
      );
    }

    try {
      // 5. Reconstrói o par de chaves.
      final keyPair = await _signatureAlgorithm.newKeyPairFromSeed(
        privateKeyBytes,
      );

      // 6. Confere se a chave pública corresponde à privada.
      final reconstructedPublicKey =
          await keyPair.extractPublicKey();

      final expectedPublicKey = base64Encode(
        reconstructedPublicKey.bytes,
      );

      final storedPublicKey = base64Encode(publicKeyBytes);

      if (expectedPublicKey != storedPublicKey) {
        keyPair.destroy();

        throw const FormatException(
          'O par de chaves da campanha é inválido.',
        );
      }

      return keyPair;
    } finally {
      // Limpa a cópia temporária da chave privada.
      privateKeyBytes.fillRange(0, privateKeyBytes.length, 0);
    }
  }
}