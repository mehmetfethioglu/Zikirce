using System.Text.Json;
using System.Text.Json.Serialization;

namespace HasibuBranchBridge.Models;

/// <summary>
/// Fiziksel PDKS terminalinin kapasite ve donanım sağlık özeti.
/// </summary>
public sealed record DeviceHealthSnapshot
{
    public string FirmwareVersion { get; init; } = string.Empty;
    public string SerialNumber { get; init; } = string.Empty;
    public int UserCount { get; init; }
    public int FaceCount { get; init; }
    public int LogCount { get; init; }
    public int LogCapacityMax { get; init; }
    public string CheckedAtUtc { get; init; } = string.Empty;
}

/// <summary>
/// Merkez Hasibu uygulamasından şube köprüsüne gönderilen tekil uzaktan komut.
/// </summary>
public sealed record BranchCommandItem
{
    public string CommandId { get; init; } = string.Empty;
    public string Action { get; init; } = string.Empty;
    public string ExpiresAtUtc { get; init; } = string.Empty;
    public JsonElement? Payload { get; init; }
}

/// <summary>
/// Drive üzerinde <c>hasibu_branch_commands_&lt;slug&gt;.enc</c> dosyasında tutulan şifreli komut kuyruğu zarfı.
/// </summary>
public sealed record BranchCommandEnvelope
{
    public int SchemaVersion { get; init; } = 1;
    public string VaultRole { get; init; } = "branch_commands";
    public string CloudProfileId { get; init; } = "default";
    public string DeviceSlug { get; init; } = string.Empty;
    public List<BranchCommandItem> Commands { get; init; } = new();
}

/// <summary>
/// Şube köprüsünün yürüttüğü komutun merkez uygulamaya geri bildirilen sonucu.
/// </summary>
public sealed record BranchCommandResultRecord
{
    public string CommandId { get; init; } = string.Empty;
    public string Action { get; init; } = string.Empty;
    public bool Success { get; init; }
    public string Message { get; init; } = string.Empty;
    public string ExecutedAtUtc { get; init; } = string.Empty;
    public DeviceHealthSnapshot? DeviceHealth { get; init; }
}
