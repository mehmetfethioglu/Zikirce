import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/cloud_sync_payload_codec.dart';
import 'package:zikirce/core/services/google_drive_cloud_files.dart';
import 'package:zikirce/core/services/google_drive_error_mapper.dart';
import 'package:zikirce/core/services/google_oauth_constants.dart';
import 'package:zikirce/core/services/google_oauth_helper.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  List<int> bodyBytes,
);

class _RouteMockAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;

  _RouteMockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final part in requestStream) {
        chunks.addAll(part);
      }
    }
    return handler(options, chunks);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, [int statusCode = 200]) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

DioException _dioError({
  required int statusCode,
  required dynamic data,
}) {
  final req = RequestOptions(path: '/drive/v3/files');
  return DioException(
    requestOptions: req,
    response: Response(
      requestOptions: req,
      statusCode: statusCode,
      data: data,
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final secureStoreMemory = <String, String>{};

  setUp(() {
    secureStoreMemory.clear();
    SharedPreferences.setMockInitialValues({});
    const secureChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
      final args = (call.arguments as Map?) ?? {};
      final key = args['key']?.toString();
      switch (call.method) {
        case 'read':
          return key != null ? secureStoreMemory[key] : null;
        case 'write':
          if (key != null) {
            secureStoreMemory[key] = args['value']?.toString() ?? '';
          }
          return null;
        case 'delete':
          if (key != null) secureStoreMemory.remove(key);
          return null;
        case 'deleteAll':
          secureStoreMemory.clear();
          return null;
        default:
          return null;
      }
    });
  });

  group('GoogleDriveErrorMapper.hasRequiredDriveScope', () {
    test('accepts drive.appdata or drive.file, rejects email/profile only', () {
      expect(
        GoogleDriveErrorMapper.hasRequiredDriveScope(
          'https://www.googleapis.com/auth/userinfo.email ${GoogleOAuthConstants.driveAppDataScope}',
        ),
        isTrue,
      );
      expect(
        GoogleDriveErrorMapper.hasRequiredDriveScope(
          '${GoogleOAuthConstants.driveFileScope} https://www.googleapis.com/auth/userinfo.profile',
        ),
        isTrue,
      );
      expect(
        GoogleDriveErrorMapper.hasRequiredDriveScope(
          'https://www.googleapis.com/auth/userinfo.email https://www.googleapis.com/auth/userinfo.profile',
        ),
        isFalse,
      );
      expect(GoogleDriveErrorMapper.hasRequiredDriveScope(''), isFalse);
      expect(GoogleDriveErrorMapper.hasRequiredDriveScope(null), isFalse);
    });
  });

  group('GoogleDriveErrorMapper.fromDioException', () {
    test('classifies 403 insufficientPermissions (Map & String) as insufficientScope without Mozilla boilerplate', () {
      final mapErr = GoogleDriveErrorMapper.fromDioException(
        _dioError(
          statusCode: 403,
          data: {
            'error': {
              'code': 403,
              'message': 'Request had insufficient authentication scopes.',
              'errors': [
                {'reason': 'insufficientPermissions', 'domain': 'global'}
              ],
            },
          },
        ),
      );
      expect(mapErr.kind, GoogleDriveErrorKind.insufficientScope);
      expect(mapErr.needsReauth, isTrue);
      expect(mapErr.toLocalizedMessage(isTurkish: true), contains('Yeniden Bağlan'));
      expect(mapErr.toLocalizedMessage(isTurkish: false), contains('Google Drive'));
      expect(mapErr.toString(), isNot(contains('developer.mozilla.org')));

      final strErr = GoogleDriveErrorMapper.fromDioException(
        _dioError(
          statusCode: 403,
          data: jsonEncode({
            'error': {
              'status': 'PERMISSION_DENIED',
              'details': [
                {'reason': 'ACCESS_TOKEN_SCOPE_INSUFFICIENT'}
              ],
            },
          }),
        ),
      );
      expect(strErr.kind, GoogleDriveErrorKind.insufficientScope);
      expect(strErr.needsReauth, isTrue);
    });

    test('classifies storageQuotaExceeded, accessNotConfigured, appNotAuthorizedToFile, and 401', () {
      final quotaErr = GoogleDriveErrorMapper.fromDioException(
        _dioError(
          statusCode: 403,
          data: {
            'error': {
              'errors': [
                {'reason': 'storageQuotaExceeded'}
              ],
            },
          },
        ),
      );
      expect(quotaErr.kind, GoogleDriveErrorKind.storageQuotaExceeded);
      expect(quotaErr.needsReauth, isFalse);

      final apiDisabledErr = GoogleDriveErrorMapper.fromDioException(
        _dioError(
          statusCode: 403,
          data: {
            'error': {
              'errors': [
                {'reason': 'accessNotConfigured'}
              ],
            },
          },
        ),
      );
      expect(apiDisabledErr.kind, GoogleDriveErrorKind.apiNotEnabled);

      final fileDioErr = _dioError(
        statusCode: 403,
        data: {
          'error': {
            'errors': [
              {'reason': 'appNotAuthorizedToFile'}
            ],
          },
        },
      );
      final fileErr = GoogleDriveErrorMapper.fromDioException(fileDioErr);
      expect(fileErr.kind, GoogleDriveErrorKind.filePermissionDenied);
      expect(GoogleDriveErrorMapper.isFilePermissionError(fileDioErr), isTrue);

      final authErr = GoogleDriveErrorMapper.fromDioException(
        _dioError(statusCode: 401, data: {'error': {'message': 'Invalid Credentials'}}),
      );
      expect(authErr.kind, GoogleDriveErrorKind.unauthenticated);
      expect(authErr.needsReauth, isTrue);
    });
  });

  group('GoogleOAuthHelper.exchangeAndSaveTokensDetailed', () {
    test('rejects tokens missing Drive scopes without persisting credentials', () async {
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((options, _) async {
          if (options.uri.toString() == GoogleOAuthConstants.tokenEndpoint) {
            return _jsonResponse({
              'access_token': 'bad_token_no_drive',
              'refresh_token': 'bad_refresh',
              'expires_in': 3600,
              'scope':
                  'https://www.googleapis.com/auth/userinfo.email https://www.googleapis.com/auth/userinfo.profile',
            });
          }
          return _jsonResponse({'email': 'should_not_fetch@example.com'});
        });

      final status = await GoogleOAuthHelper.exchangeAndSaveTokensDetailed(
        code: 'auth_code_1',
        codeVerifier: 'verifier_1',
        redirectUri: GoogleOAuthConstants.redirectUri,
        dioClient: dio,
      );

      expect(status, GoogleOAuthExchangeStatus.missingDriveScope);
      expect(secureStoreMemory[GoogleOAuthConstants.accessTokenKey], isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(GoogleOAuthConstants.userEmailKey), isNull);
    });

    test('persists tokens and granted scopes when drive.file or drive.appdata is granted', () async {
      const granted =
          '${GoogleOAuthConstants.driveFileScope} https://www.googleapis.com/auth/userinfo.email';
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((options, _) async {
          if (options.uri.toString() == GoogleOAuthConstants.tokenEndpoint) {
            return _jsonResponse({
              'access_token': 'valid_drive_token',
              'refresh_token': 'valid_refresh_token',
              'expires_in': 3600,
              'scope': granted,
            });
          }
          if (options.uri.toString() == GoogleOAuthConstants.userInfoEndpoint) {
            return _jsonResponse({
              'email': 'celal@example.com',
              'name': 'Celal Koyuncu',
            });
          }
          return _jsonResponse({}, 404);
        });

      final status = await GoogleOAuthHelper.exchangeAndSaveTokensDetailed(
        code: 'auth_code_2',
        codeVerifier: 'verifier_2',
        redirectUri: GoogleOAuthConstants.redirectUri,
        dioClient: dio,
      );

      expect(status, GoogleOAuthExchangeStatus.success);
      expect(
        secureStoreMemory[GoogleOAuthConstants.accessTokenKey],
        'valid_drive_token',
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(GoogleOAuthConstants.grantedScopesKey),
        granted,
      );
      expect(prefs.getString(GoogleOAuthConstants.userEmailKey), 'celal@example.com');
    });
  });

  group('GoogleDriveCloudFiles.uploadBackupContent', () {
    test('falls back from appDataFolder 403 to drive root and succeeds', () async {
      final seenSpaces = <String?>[];
      final seenMethods = <String>[];
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((options, _) async {
          seenMethods.add('${options.method} ${options.uri.path}');
          if (options.method == 'GET') {
            final space = options.queryParameters['spaces']?.toString();
            seenSpaces.add(space);
            if (space == 'appDataFolder') {
              return _jsonResponse({
                'error': {
                  'errors': [
                    {'reason': 'insufficientPermissions'}
                  ],
                },
              }, 403);
            }
            return _jsonResponse({'files': []});
          }
          return _jsonResponse({'id': 'new_file_id'});
        });

      final cloudFiles = GoogleDriveCloudFiles(dio: dio);
      await cloudFiles.uploadBackupContent(
        token: 'tok',
        jsonContent: '{"ok":true}',
        streak: 5,
      );

      expect(seenSpaces, ['appDataFolder', 'drive']);
      expect(
        seenMethods.where((m) => m.startsWith('POST ')).length,
        equals(2),
      );
    });

    test('recovers when PATCH on existing drive file returns 403 appNotAuthorizedToFile by creating a new file', () async {
      var postCount = 0;
      var patchAttempted = false;
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((options, _) async {
          if (options.method == 'GET') {
            final space = options.queryParameters['spaces']?.toString();
            if (space == 'appDataFolder') {
              return _jsonResponse({
                'error': {
                  'errors': [
                    {'reason': 'insufficientPermissions'}
                  ],
                },
              }, 403);
            }
            return _jsonResponse({
              'files': [
                {'id': 'unowned_file_123'}
              ],
            });
          }
          if (options.method == 'PATCH') {
            patchAttempted = true;
            return _jsonResponse({
              'error': {
                'errors': [
                  {'reason': 'appNotAuthorizedToFile'}
                ],
              },
            }, 403);
          }
          if (options.method == 'POST') {
            postCount++;
            return _jsonResponse({'id': 'fresh_owned_$postCount'});
          }
          return _jsonResponse({}, 404);
        });

      final cloudFiles = GoogleDriveCloudFiles(dio: dio);
      await cloudFiles.uploadBackupContent(
        token: 'tok',
        jsonContent: '{"ok":true}',
        streak: 7,
      );

      expect(patchAttempted, isTrue);
      expect(postCount, equals(2));
    });

    test('throws GoogleDriveApiException(insufficientScope) when both spaces return 403', () async {
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((_, __) async {
          return _jsonResponse({
            'error': {
              'errors': [
                {'reason': 'insufficientPermissions'}
              ],
            },
          }, 403);
        });

      final cloudFiles = GoogleDriveCloudFiles(dio: dio);
      await expectLater(
        () => cloudFiles.uploadBackupContent(
          token: 'tok',
          jsonContent: '{"ok":true}',
          streak: 1,
        ),
        throwsA(
          isA<GoogleDriveApiException>()
              .having((e) => e.kind, 'kind', GoogleDriveErrorKind.insufficientScope)
              .having((e) => e.needsReauth, 'needsReauth', isTrue),
        ),
      );
    });

    test('immediately throws storageQuotaExceeded without falling back to drive space', () async {
      final seenSpaces = <String?>[];
      final dio = Dio()
        ..httpClientAdapter = _RouteMockAdapter((options, _) async {
          seenSpaces.add(options.queryParameters['spaces']?.toString());
          return _jsonResponse({
            'error': {
              'errors': [
                {'reason': 'storageQuotaExceeded'}
              ],
            },
          }, 403);
        });

      final cloudFiles = GoogleDriveCloudFiles(dio: dio);
      await expectLater(
        () => cloudFiles.uploadBackupContent(
          token: 'tok',
          jsonContent: '{"ok":true}',
          streak: 1,
        ),
        throwsA(
          isA<GoogleDriveApiException>().having(
            (e) => e.kind,
            'kind',
            GoogleDriveErrorKind.storageQuotaExceeded,
          ),
        ),
      );
      expect(seenSpaces, ['appDataFolder']);
    });
  });

  group('CloudSyncAuthBackoff', () {
    test('treats GoogleDriveApiException(insufficientScope, 403) as auth denied', () {
      const ex = GoogleDriveApiException(
        kind: GoogleDriveErrorKind.insufficientScope,
        statusCode: 403,
      );
      expect(CloudSyncAuthBackoff.isAuthDeniedException(ex), isTrue);
    });
  });
}
