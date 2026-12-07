using HasibuBranchBridge.Models;

namespace HasibuBranchBridge.Protocol;

/// <summary>
/// Şube yüz tanıma / parmak izi terminaline çift yönlü erişim sözleşmesi (DIP).
/// </summary>
public interface ITerminalClient : IAsyncDisposable
{
    bool IsConnected { get; }
    event EventHandler<AttendanceRecord>? RealtimeLogReceived;
    event EventHandler<string>? Disconnected;

    Task ConnectAsync(CancellationToken ct = default);
    Task EnableRealtimeEventsAsync(CancellationToken ct = default);
    Task<List<AttendanceRecord>> FetchAttendanceLogsAsync(CancellationToken ct = default);
    Task<List<DeviceUserRecord>> FetchDeviceUsersAsync(CancellationToken ct = default);
    Task<bool> SendKeepAliveAsync(CancellationToken ct = default);
    Task<bool> SyncDeviceTimeAsync(DateTime? targetTime = null, CancellationToken ct = default);
    Task<bool> UpsertDeviceUserAsync(int uid, string cardNo, string fullName, int role = 0, CancellationToken ct = default);
    Task<bool> DeleteDeviceUserByUidAsync(int uid, CancellationToken ct = default);
    Task<DeviceHealthSnapshot?> GetDeviceHealthAsync(CancellationToken ct = default);
    Task<bool> ClearAttendanceLogsAsync(CancellationToken ct = default);
    Task DisconnectAsync();
}
