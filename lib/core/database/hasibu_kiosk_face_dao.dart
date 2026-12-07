import 'package:flutter/foundation.dart';

import 'hasibu_database.dart';

@immutable
class StoredFaceEmbeddingRecord {
  final int employeeId;
  final String encryptedVectorPayload;
  final String modelVersion;
  final bool kvkkConsentVerified;
  final String enrolledAt;

  const StoredFaceEmbeddingRecord({
    required this.employeeId,
    required this.encryptedVectorPayload,
    required this.modelVersion,
    required this.kvkkConsentVerified,
    required this.enrolledAt,
  });
}

/// Kiosk modu için AES-256-GCM şifreli yüz vektörü (embedding) kasası DAO'su.
/// Ham yüz fotoğrafı asla veritabanında tutulmaz; yalnızca geri döndürülemez şifreli vektör saklanır.
extension HasibuKioskFaceDao on HasibuDatabase {
  void initKioskFaceSchema() {
    rawDb.execute('''
      CREATE TABLE IF NOT EXISTS employee_face_embeddings (
        employee_id INTEGER PRIMARY KEY,
        encrypted_vector_payload TEXT NOT NULL,
        model_version TEXT NOT NULL DEFAULT 'mobilefacenet_v1',
        kvkk_consent_verified INTEGER NOT NULL DEFAULT 0,
        enrolled_at TEXT NOT NULL
      );
    ''');
  }

  void upsertEncryptedFaceEmbedding({
    required int employeeId,
    required String encryptedVectorPayload,
    required bool kvkkConsentVerified,
    String modelVersion = 'mobilefacenet_v1',
  }) {
    if (!kvkkConsentVerified) {
      throw StateError(
        'KVKK açık rızası doğrulanmadan yüz şablonu kaydedilemez.',
      );
    }
    final stmt = rawDb.prepare('''
      INSERT OR REPLACE INTO employee_face_embeddings (
        employee_id, encrypted_vector_payload, model_version,
        kvkk_consent_verified, enrolled_at
      ) VALUES (?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        employeeId,
        encryptedVectorPayload,
        modelVersion,
        1,
        DateTime.now().toUtc().toIso8601String(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  StoredFaceEmbeddingRecord? getEncryptedFaceEmbedding(int employeeId) {
    final stmt = rawDb.prepare(
      'SELECT * FROM employee_face_embeddings WHERE employee_id = ?',
    );
    try {
      final rows = stmt.select([employeeId]);
      if (rows.isEmpty) return null;
      final r = rows.first;
      return StoredFaceEmbeddingRecord(
        employeeId: r['employee_id'] as int,
        encryptedVectorPayload: r['encrypted_vector_payload'] as String,
        modelVersion: (r['model_version'] as String?) ?? 'mobilefacenet_v1',
        kvkkConsentVerified: ((r['kvkk_consent_verified'] as int?) ?? 0) == 1,
        enrolledAt: (r['enrolled_at'] as String?) ?? '',
      );
    } finally {
      stmt.dispose();
    }
  }

  List<StoredFaceEmbeddingRecord> getAllEncryptedFaceEmbeddings() {
    final rows = rawDb.select(
      'SELECT * FROM employee_face_embeddings ORDER BY employee_id ASC',
    );
    return rows
        .map(
          (r) => StoredFaceEmbeddingRecord(
            employeeId: r['employee_id'] as int,
            encryptedVectorPayload: r['encrypted_vector_payload'] as String,
            modelVersion: (r['model_version'] as String?) ?? 'mobilefacenet_v1',
            kvkkConsentVerified:
                ((r['kvkk_consent_verified'] as int?) ?? 0) == 1,
            enrolledAt: (r['enrolled_at'] as String?) ?? '',
          ),
        )
        .toList(growable: false);
  }

  List<int> listEnrolledFaceEmployeeIds() {
    final rows = rawDb.select(
      'SELECT employee_id FROM employee_face_embeddings WHERE kvkk_consent_verified = 1 ORDER BY employee_id ASC',
    );
    return rows.map((r) => r['employee_id'] as int).toList(growable: false);
  }

  /// Tek tıkla personelin biyometrik şablonunu kalıcı olarak imha eder (KVKK Unutulma Hakkı).
  bool deleteFaceEmbedding(int employeeId) {
    final stmt = rawDb.prepare(
      'DELETE FROM employee_face_embeddings WHERE employee_id = ?',
    );
    try {
      stmt.execute([employeeId]);
      return rawDb.updatedRows > 0;
    } finally {
      stmt.dispose();
    }
  }

  /// Tüm biyometrik şablonları topluca imha eder.
  int purgeAllFaceEmbeddings() {
    rawDb.execute('DELETE FROM employee_face_embeddings');
    return rawDb.updatedRows;
  }
}
