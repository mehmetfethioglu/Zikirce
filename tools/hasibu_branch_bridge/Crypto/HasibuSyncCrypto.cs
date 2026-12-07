using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization.Metadata;
using HasibuBranchBridge.Models;

namespace HasibuBranchBridge.Crypto;

/// <summary>
/// Hasibu Dart <c>HasibuSecurityService.encryptSyncJsonPayload</c> ile bit-düzeyinde uyumlu
/// AES-256-GCM zarf şifreleme ve çözme motoru.
/// </summary>
public static class HasibuSyncCrypto
{
    private const string KeyContextLabel = "hasibu_drive_aes256_gcm";
    private const string VaultRole = "branch_inbox";
    private const string CommandsVaultRole = "branch_commands";
    private const string EnvelopeFormat = "hasibu_aes256_gcm_v1";

    public static string DeriveAccountWorkspaceKey(string googleEmail, string? cloudProfileId = "default")
    {
        var cleanEmail = (googleEmail ?? string.Empty).Trim().ToLowerInvariant();
        var rawProfile = (cloudProfileId ?? string.Empty).Trim().ToLowerInvariant();
        var cleanProfile = string.IsNullOrEmpty(rawProfile) ? "default" : rawProfile;

        var passwordBytes = Encoding.UTF8.GetBytes($"{cleanEmail}|{cleanProfile}");
        var saltBytes = Encoding.UTF8.GetBytes($"hasibu-cloud-account-vault-v1:{cleanProfile}");
        var derived = Rfc2898DeriveBytes.Pbkdf2(
            passwordBytes,
            saltBytes,
            10_000,
            HashAlgorithmName.SHA256,
            32);
        return Convert.ToHexStringLower(derived);
    }

    public static byte[] Derive256BitKey(string workspaceKey)
    {
        var trimmed = (workspaceKey ?? string.Empty).Trim();
        if (string.IsNullOrEmpty(trimmed))
        {
            throw new ArgumentException("Workspace Key boş olamaz.", nameof(workspaceKey));
        }

        using var hmac = new HMACSHA256(Encoding.UTF8.GetBytes(KeyContextLabel));
        return hmac.ComputeHash(Encoding.UTF8.GetBytes(trimmed));
    }

    public static string EncryptBranchInbox(
        BranchInboxPayload payload,
        string workspaceKey,
        string keyMode = "workspace_key")
    {
        var normalizedPayload = payload with { VaultRole = VaultRole };
        var plainJson = JsonSerializer.Serialize(normalizedPayload, BridgeJsonContext.Default.BranchInboxPayload);
        return EncryptJsonCore(plainJson, workspaceKey, VaultRole, keyMode);
    }

    public static string EncryptBranchCommands(
        BranchCommandEnvelope payload,
        string workspaceKey,
        string keyMode = "workspace_key")
    {
        var normalized = payload with { VaultRole = CommandsVaultRole };
        var plainJson = JsonSerializer.Serialize(normalized, BridgeJsonContext.Default.BranchCommandEnvelope);
        return EncryptJsonCore(plainJson, workspaceKey, CommandsVaultRole, keyMode);
    }

    public static BranchInboxPayload DecryptBranchInbox(string rawEnvelope, string workspaceKey) =>
        DecryptJsonCore(rawEnvelope, workspaceKey, VaultRole, BridgeJsonContext.Default.BranchInboxPayload);

    public static BranchCommandEnvelope DecryptBranchCommands(string rawEnvelope, string workspaceKey) =>
        DecryptJsonCore(rawEnvelope, workspaceKey, CommandsVaultRole, BridgeJsonContext.Default.BranchCommandEnvelope);

    private static string EncryptJsonCore(
        string plainJson,
        string workspaceKey,
        string vaultRole,
        string keyMode)
    {
        var keyBytes = Derive256BitKey(workspaceKey);
        var plainBytes = Encoding.UTF8.GetBytes(plainJson);
        var aadBytes = Encoding.UTF8.GetBytes($"hasibu-sync-v1:{vaultRole}");

        var nonce = RandomNumberGenerator.GetBytes(12);
        var cipherBytes = new byte[plainBytes.Length];
        var tag = new byte[16];

        using (var aes = new AesGcm(keyBytes, tagSizeInBytes: 16))
        {
            aes.Encrypt(nonce, plainBytes, cipherBytes, tag, aadBytes);
        }

        var envelope = new BranchInboxEnvelope
        {
            Format = EnvelopeFormat,
            VaultRole = vaultRole,
            KeyMode = string.IsNullOrWhiteSpace(keyMode) ? "workspace_key" : keyMode.Trim(),
            EncryptedAt = DateTime.UtcNow.ToString("O"),
            Iv = Convert.ToBase64String(nonce),
            Tag = Convert.ToBase64String(tag),
            Ciphertext = Convert.ToBase64String(cipherBytes),
        };
        return JsonSerializer.Serialize(envelope, BridgeJsonContext.Default.BranchInboxEnvelope);
    }

    private static T DecryptJsonCore<T>(
        string rawEnvelope,
        string workspaceKey,
        string expectedVaultRole,
        JsonTypeInfo<T> jsonTypeInfo)
    {
        var envelope = JsonSerializer.Deserialize(rawEnvelope, BridgeJsonContext.Default.BranchInboxEnvelope)
            ?? throw new FormatException("Geçersiz şube zarfı.");

        if (!string.Equals(envelope.Format, EnvelopeFormat, StringComparison.Ordinal))
        {
            throw new FormatException($"Desteklenmeyen zarf biçimi: {envelope.Format}");
        }
        if (!string.Equals(envelope.VaultRole, expectedVaultRole, StringComparison.Ordinal))
        {
            throw new InvalidOperationException($"Rol izolasyonu ihlali: {envelope.VaultRole}");
        }

        var keyBytes = Derive256BitKey(workspaceKey);
        var nonce = Convert.FromBase64String(envelope.Iv);
        var tag = Convert.FromBase64String(envelope.Tag);
        var cipherBytes = Convert.FromBase64String(envelope.Ciphertext);
        var plainBytes = new byte[cipherBytes.Length];
        var aadBytes = Encoding.UTF8.GetBytes($"hasibu-sync-v1:{expectedVaultRole}");

        using (var aes = new AesGcm(keyBytes, tagSizeInBytes: 16))
        {
            aes.Decrypt(nonce, cipherBytes, tag, plainBytes, aadBytes);
        }

        var clearJson = Encoding.UTF8.GetString(plainBytes);
        return JsonSerializer.Deserialize(clearJson, jsonTypeInfo)
            ?? throw new FormatException("Çözülen zarf içeriği boş.");
    }
}
