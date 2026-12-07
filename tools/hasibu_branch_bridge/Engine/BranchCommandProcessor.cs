using System.Globalization;
using System.Text.Json;
using HasibuBranchBridge.Models;
using HasibuBranchBridge.Protocol;

namespace HasibuBranchBridge.Engine;

/// <summary>
/// Merkez Hasibu uygulamasından gelen replay/TTL korumalı uzaktan komutları yürütür.
/// </summary>
public sealed class BranchCommandProcessor
{
    private readonly HashSet<string> _processedCommandIds = new(StringComparer.Ordinal);
    private readonly object _sync = new();

    public async Task<List<BranchCommandResultRecord>> ProcessCommandsAsync(
        BranchCommandEnvelope envelope,
        ITerminalClient terminal,
        Func<CancellationToken, Task<bool>>? clearLocalAndCloudCheck = null,
        DateTime? nowUtc = null,
        CancellationToken ct = default)
    {
        var results = new List<BranchCommandResultRecord>();
        if (envelope.Commands.Count == 0) return results;

        var effectiveNow = (nowUtc ?? DateTime.UtcNow).ToUniversalTime();
        foreach (var cmd in envelope.Commands)
        {
            if (string.IsNullOrWhiteSpace(cmd.CommandId)) continue;

            bool alreadyProcessed;
            lock (_sync)
            {
                alreadyProcessed = !_processedCommandIds.Add(cmd.CommandId);
            }
            if (alreadyProcessed)
            {
                results.Add(new BranchCommandResultRecord
                {
                    CommandId = cmd.CommandId,
                    Action = cmd.Action,
                    Success = false,
                    Message = "Tekrarlı komut kimliği (replay koruması).",
                    ExecutedAtUtc = effectiveNow.ToString("O"),
                });
                continue;
            }

            if (DateTime.TryParse(cmd.ExpiresAtUtc, CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal, out var exp) &&
                effectiveNow >= exp)
            {
                results.Add(new BranchCommandResultRecord
                {
                    CommandId = cmd.CommandId,
                    Action = cmd.Action,
                    Success = false,
                    Message = "Komut geçerlilik süresi (TTL) dolmuş.",
                    ExecutedAtUtc = effectiveNow.ToString("O"),
                });
                continue;
            }

            results.Add(await ExecuteSingleAsync(cmd, terminal, effectiveNow, ct).ConfigureAwait(false));
        }
        return results;
    }

    private static async Task<BranchCommandResultRecord> ExecuteSingleAsync(
        BranchCommandItem cmd,
        ITerminalClient terminal,
        DateTime nowUtc,
        CancellationToken ct)
    {
        try
        {
            switch ((cmd.Action ?? string.Empty).Trim().ToLowerInvariant())
            {
                case "sync_clock":
                {
                    var ok = await terminal.SyncDeviceTimeAsync(null, ct).ConfigureAwait(false);
                    return MakeResult(cmd, ok, ok ? "Terminal saati eşitlendi." : "Saat eşitleme reddedildi.", nowUtc);
                }
                case "health_check":
                {
                    var health = await terminal.GetDeviceHealthAsync(ct).ConfigureAwait(false);
                    return MakeResult(cmd, health != null, health != null ? "Terminal sağlık bilgisi okundu." : "Sağlık bilgisi alınamadı.", nowUtc, health);
                }
                case "sync_staff":
                {
                    if (cmd.Payload is { ValueKind: JsonValueKind.Object } obj &&
                        obj.TryGetProperty("uid", out var uidEl) &&
                        obj.TryGetProperty("cardNo", out var cardEl) &&
                        obj.TryGetProperty("fullName", out var nameEl))
                    {
                        var ok = await terminal.UpsertDeviceUserAsync(
                            uidEl.GetInt32(),
                            cardEl.GetString() ?? string.Empty,
                            nameEl.GetString() ?? string.Empty,
                            0,
                            ct).ConfigureAwait(false);
                        return MakeResult(cmd, ok, ok ? "Personel terminale yazıldı." : "Personel yazılamadı.", nowUtc);
                    }
                    return MakeResult(cmd, false, "Geçersiz sync_staff payload.", nowUtc);
                }
                case "delete_user":
                {
                    if (cmd.Payload is { ValueKind: JsonValueKind.Object } obj &&
                        obj.TryGetProperty("uid", out var uidEl))
                    {
                        var ok = await terminal.DeleteDeviceUserByUidAsync(uidEl.GetInt32(), ct).ConfigureAwait(false);
                        return MakeResult(cmd, ok, ok ? "Personel terminalden silindi." : "Personel silinemedi.", nowUtc);
                    }
                    return MakeResult(cmd, false, "Geçersiz delete_user payload.", nowUtc);
                }
                case "clear_attlog":
                {
                    var ok = await terminal.ClearAttendanceLogsAsync(ct).ConfigureAwait(false);
                    return MakeResult(cmd, ok, ok ? "Terminal hareket hafızası temizlendi." : "Hafıza temizlenemedi.", nowUtc);
                }
                default:
                    return MakeResult(cmd, false, $"Bilinmeyen komut: {cmd.Action}", nowUtc);
            }
        }
        catch (Exception ex)
        {
            return MakeResult(cmd, false, $"Komut hatası: {ex.Message}", nowUtc);
        }
    }

    private static BranchCommandResultRecord MakeResult(
        BranchCommandItem cmd,
        bool success,
        string message,
        DateTime nowUtc,
        DeviceHealthSnapshot? health = null) => new()
        {
            CommandId = cmd.CommandId,
            Action = cmd.Action,
            Success = success,
            Message = message,
            ExecutedAtUtc = nowUtc.ToString("O"),
            DeviceHealth = health,
        };
}
