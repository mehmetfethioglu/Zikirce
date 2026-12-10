/// Google OAuth ve Drive kimlik/anahtar sabitleri (0 iç bağımlılık).
class GoogleOAuthConstants {
  static const String clientId =
      '497197680323-k954rqrvtjfk5qv83heimbs8k1fe8t5m.apps.googleusercontent.com';
  static const String redirectUri = 'com.akarworks.zikirce://';
  static const String authEndpoint =
      'https://accounts.google.com/o/oauth2/v2/auth';
  static const String tokenEndpoint = 'https://oauth2.googleapis.com/token';
  static const String userInfoEndpoint =
      'https://www.googleapis.com/oauth2/v3/userinfo';
  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const String driveFileScope =
      'https://www.googleapis.com/auth/drive.file';
  static const String driveScope =
      '$driveAppDataScope $driveFileScope https://www.googleapis.com/auth/userinfo.email https://www.googleapis.com/auth/userinfo.profile';

  static const String accessTokenKey = 'GoogleDrive_AccessToken';
  static const String refreshTokenKey = 'GoogleDrive_RefreshToken';
  static const String tokenExpiryKey = 'GoogleDrive_TokenExpiry';
  static const String grantedScopesKey = 'GoogleDrive_GrantedScopes';
  static const String userEmailKey = 'GoogleDrive_UserEmail';
  static const String userNameKey = 'GoogleDrive_UserName';
}
