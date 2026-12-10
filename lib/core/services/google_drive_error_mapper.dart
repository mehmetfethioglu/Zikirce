import 'dart:convert';
import 'package:dio/dio.dart';
import 'google_oauth_constants.dart';

/// Google Drive API hata türleri.
enum GoogleDriveErrorKind {
  insufficientScope,
  unauthenticated,
  storageQuotaExceeded,
  apiNotEnabled,
  rateLimited,
  filePermissionDenied,
  network,
  unknown,
}

/// Kullanıcı dostu, yerelleştirilebilir Google Drive API istisnası.
class GoogleDriveApiException implements Exception {
  final GoogleDriveErrorKind kind;
  final int? statusCode;
  final String? apiReason;
  final String? apiMessage;

  const GoogleDriveApiException({
    required this.kind,
    this.statusCode,
    this.apiReason,
    this.apiMessage,
  });

  bool get needsReauth =>
      kind == GoogleDriveErrorKind.insufficientScope ||
      kind == GoogleDriveErrorKind.unauthenticated;

  String toLocalizedMessage({required bool isTurkish}) {
    final reasonSuffix = (apiReason != null && apiReason!.isNotEmpty)
        ? ' [$apiReason]'
        : '';
    return switch (kind) {
      GoogleDriveErrorKind.insufficientScope => isTurkish
          ? 'Google Drive yedekleme izni eksik veya onaylanmamış. Lütfen "Yeniden Bağlan" ile giriş yapıp Google ekranındaki Drive izin kutucuklarını işaretleyin.'
          : 'Google Drive backup permission is missing or was not granted. Please reconnect and check the Google Drive permission boxes on the sign-in screen.',
      GoogleDriveErrorKind.unauthenticated => isTurkish
          ? 'Google oturumunuzun süresi dolmuş. Lütfen hesabınızı yeniden bağlayın.'
          : 'Your Google session has expired. Please reconnect your account.',
      GoogleDriveErrorKind.storageQuotaExceeded => isTurkish
          ? 'Google Drive depolama kotanız dolmuş. Yer açıp yeniden deneyin.'
          : 'Your Google Drive storage quota is full. Free up space and try again.',
      GoogleDriveErrorKind.apiNotEnabled => isTurkish
          ? 'Google Drive API erişimi şu anda etkin değil$reasonSuffix.'
          : 'Google Drive API access is currently not enabled$reasonSuffix.',
      GoogleDriveErrorKind.rateLimited => isTurkish
          ? 'Google Drive istek sınırına ulaşıldı. Biraz sonra tekrar deneyin.'
          : 'Google Drive rate limit reached. Please try again shortly.',
      GoogleDriveErrorKind.filePermissionDenied => isTurkish
          ? 'Buluttaki yedek dosyasına yazma izni reddedildi$reasonSuffix. Yeniden bağlanmayı deneyin.'
          : 'Write permission to the cloud backup file was denied$reasonSuffix. Try reconnecting.',
      GoogleDriveErrorKind.network => isTurkish
          ? 'İnternet bağlantısı zaman aşımına uğradı veya kurulamadı.'
          : 'Network connection timed out or could not be established.',
      GoogleDriveErrorKind.unknown => isTurkish
          ? 'Google Drive işlemi başarısız oldu (HTTP ${statusCode ?? '?'})$reasonSuffix.'
          : 'Google Drive operation failed (HTTP ${statusCode ?? '?'})$reasonSuffix.',
    };
  }

  @override
  String toString() => toLocalizedMessage(isTurkish: true);
}

/// Google Drive HTTP/OAuth hata ayrıştırıcısı ve kapsam doğrulayıcısı.
abstract final class GoogleDriveErrorMapper {
  static bool hasRequiredDriveScope(String? scopeString) {
    if (scopeString == null || scopeString.trim().isEmpty) return false;
    final tokens = scopeString.trim().split(RegExp(r'\s+')).toSet();
    return tokens.contains(GoogleOAuthConstants.driveAppDataScope) ||
        tokens.contains(GoogleOAuthConstants.driveFileScope);
  }

  static ({String? reason, String? message}) extractGoogleErrorDetails(
    dynamic responseData,
  ) {
    dynamic data = responseData;
    if (data is String && data.trim().isNotEmpty) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        return (reason: null, message: data.trim());
      }
    }
    if (data is! Map) return (reason: null, message: null);
    final error = data['error'];
    if (error is String) {
      return (
        reason: error,
        message: data['error_description']?.toString(),
      );
    }
    if (error is! Map) return (reason: null, message: null);

    String? reason;
    final errors = error['errors'];
    if (errors is List && errors.isNotEmpty && errors.first is Map) {
      reason = (errors.first as Map)['reason']?.toString();
    }
    if (reason == null || reason.isEmpty) {
      final details = error['details'];
      if (details is List && details.isNotEmpty && details.first is Map) {
        reason = (details.first as Map)['reason']?.toString();
      }
    }
    reason ??= error['status']?.toString();
    final message = error['message']?.toString();
    return (reason: reason, message: message);
  }

  static GoogleDriveApiException fromDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const GoogleDriveApiException(kind: GoogleDriveErrorKind.network);
    }
    final statusCode = e.response?.statusCode;
    final details = extractGoogleErrorDetails(e.response?.data);
    final combined =
        '${details.reason ?? ''} ${details.message ?? ''}'.toLowerCase();

    if (statusCode == 401) {
      return GoogleDriveApiException(
        kind: GoogleDriveErrorKind.unauthenticated,
        statusCode: statusCode,
        apiReason: details.reason,
        apiMessage: details.message,
      );
    }
    if (statusCode == 429) {
      return GoogleDriveApiException(
        kind: GoogleDriveErrorKind.rateLimited,
        statusCode: statusCode,
        apiReason: details.reason,
        apiMessage: details.message,
      );
    }
    if (statusCode == 403) {
      return GoogleDriveApiException(
        kind: _classify403Kind(combined),
        statusCode: statusCode,
        apiReason: details.reason,
        apiMessage: details.message,
      );
    }
    return GoogleDriveApiException(
      kind: GoogleDriveErrorKind.unknown,
      statusCode: statusCode,
      apiReason: details.reason,
      apiMessage: details.message,
    );
  }

  static GoogleDriveErrorKind _classify403Kind(String combined) {
    if (combined.contains('storagequotaexceeded')) {
      return GoogleDriveErrorKind.storageQuotaExceeded;
    }
    if (combined.contains('accessnotconfigured')) {
      return GoogleDriveErrorKind.apiNotEnabled;
    }
    if (combined.contains('ratelimitexceeded') ||
        combined.contains('userratelimitexceeded') ||
        combined.contains('dailylimitexceeded')) {
      return GoogleDriveErrorKind.rateLimited;
    }
    if (combined.contains('appnotauthorizedtofile') ||
        combined.contains('insufficientfilepermissions') ||
        combined.contains('cannotmodifycontentrestriction') ||
        combined.contains('cannotmodifyappproperties')) {
      return GoogleDriveErrorKind.filePermissionDenied;
    }
    if (combined.contains('insufficientpermissions') ||
        combined.contains('access_token_scope_insufficient') ||
        combined.contains('permission_denied') ||
        combined.contains('insufficient')) {
      return GoogleDriveErrorKind.insufficientScope;
    }
    return GoogleDriveErrorKind.insufficientScope;
  }

  static bool isFilePermissionError(DioException e) =>
      fromDioException(e).kind == GoogleDriveErrorKind.filePermissionDenied;

  static bool isReauthRequired(Object error) {
    if (error is GoogleDriveApiException) return error.needsReauth;
    if (error is DioException) return fromDioException(error).needsReauth;
    return false;
  }

  static String formatUserError(Object error, {required bool isTurkish}) {
    if (error is GoogleDriveApiException) {
      return error.toLocalizedMessage(isTurkish: isTurkish);
    }
    if (error is DioException) {
      return fromDioException(error).toLocalizedMessage(isTurkish: isTurkish);
    }
    final raw = error.toString().trim();
    return raw.startsWith('Exception: ') ? raw.substring(11).trim() : raw;
  }
}
