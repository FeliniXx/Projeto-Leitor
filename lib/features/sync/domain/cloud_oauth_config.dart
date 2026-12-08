import '../../../core/network/oauth2_pkce_client.dart';
import 'cloud_storage_provider.dart';

/// Compile-time `--dart-define` OAuth configuration so Client IDs stay outside git.
const String kGoogleDriveClientId =
    String.fromEnvironment('GOOGLE_DRIVE_CLIENT_ID', defaultValue: '');
const String kGoogleDriveRedirectUri = String.fromEnvironment(
  'GOOGLE_DRIVE_REDIRECT_URI',
  defaultValue: 'com.projetoleitor.app:/oauth2redirect',
);
const String kOneDriveClientId =
    String.fromEnvironment('ONEDRIVE_CLIENT_ID', defaultValue: '');
const String kDropboxClientId =
    String.fromEnvironment('DROPBOX_CLIENT_ID', defaultValue: '');

/// Resolves per-provider [OAuth2ProviderConfig] instances from build-time defines
/// (or test overrides), returning `null` when a provider is not configured.
class CloudOAuthEnvironment {
  const CloudOAuthEnvironment({
    this.googleDriveClientId = kGoogleDriveClientId,
    this.googleDriveRedirectUri = kGoogleDriveRedirectUri,
    this.oneDriveClientId = kOneDriveClientId,
    this.dropboxClientId = kDropboxClientId,
  });

  final String googleDriveClientId;
  final String googleDriveRedirectUri;
  final String oneDriveClientId;
  final String dropboxClientId;

  OAuth2ProviderConfig? configFor(CloudProviderType type) {
    switch (type) {
      case CloudProviderType.googleDrive:
        final id = googleDriveClientId.trim();
        if (id.isEmpty) return null;
        final redirect = googleDriveRedirectUri.trim();
        return OAuth2ProviderConfig.googleDrive(
          clientId: id,
          redirectUri: redirect.isEmpty
              ? 'com.projetoleitor.app:/oauth2redirect'
              : redirect,
        );
      case CloudProviderType.oneDrive:
        final id = oneDriveClientId.trim();
        if (id.isEmpty) return null;
        return OAuth2ProviderConfig.oneDrive(clientId: id);
      case CloudProviderType.dropbox:
        final id = dropboxClientId.trim();
        if (id.isEmpty) return null;
        return OAuth2ProviderConfig.dropbox(clientId: id);
    }
  }

  bool isConfigured(CloudProviderType type) => configFor(type) != null;
}
