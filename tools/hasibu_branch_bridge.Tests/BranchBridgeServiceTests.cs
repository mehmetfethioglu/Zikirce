using System.Runtime.InteropServices;
using System.Text;
using HasibuBranchBridge.Cloud;
using HasibuBranchBridge.Engine;
using HasibuBranchBridge.Models;
using HasibuBranchBridge.Platform;
using HasibuBranchBridge.Protocol;
using HasibuBranchBridge.Storage;
using Xunit;

namespace HasibuBranchBridge.Tests;

public class BranchBridgeServiceTests
{
    private sealed class FakeTerminalClient : ITerminalClient
    {
        public bool IsConnected { get; private set; }
        public List<AttendanceRecord> LogsToReturn { get; } = new();
        public List<DeviceUserRecord> UsersToReturn { get; } = new();
        public int ConnectCount { get; private set; }
        public int FetchCount { get; private set; }
        public bool KeepAliveResult { get; set; } = true;

        public event EventHandler<AttendanceRecord>? RealtimeLogReceived;
        public event EventHandler<string>? Disconnected;

        public Task ConnectAsync(CancellationToken ct = default)
        {
            ConnectCount++;
            IsConnected = true;
            return Task.CompletedTask;
        }

        public Task EnableRealtimeEventsAsync(CancellationToken ct = default) => Task.CompletedTask;

        public Task<List<AttendanceRecord>> FetchAttendanceLogsAsync(CancellationToken ct = default)
        {
            FetchCount++;
            return Task.FromResult(LogsToReturn.ToList());
        }

        public Task<List<DeviceUserRecord>> FetchDeviceUsersAsync(CancellationToken ct = default) =>
            Task.FromResult(UsersToReturn.ToList());

        public Task<bool> SendKeepAliveAsync(CancellationToken ct = default) =>
            Task.FromResult(KeepAliveResult);

        public Task<bool> SyncDeviceTimeAsync(DateTime? targetTime = null, CancellationToken ct = default)
        {
            SyncClockCalls++;
            return Task.FromResult(true);
        }

        public Task<bool> UpsertDeviceUserAsync(int uid, string cardNo, string fullName, int role = 0, CancellationToken ct = default)
        {
            UpsertUserCalls++;
            return Task.FromResult(true);
        }

        public Task<bool> DeleteDeviceUserByUidAsync(int uid, CancellationToken ct = default)
        {
            DeleteUserCalls++;
            return Task.FromResult(true);
        }

        public Task<DeviceHealthSnapshot?> GetDeviceHealthAsync(CancellationToken ct = default) =>
            Task.FromResult<DeviceHealthSnapshot?>(HealthToReturn);

        public Task<bool> ClearAttendanceLogsAsync(CancellationToken ct = default)
        {
            ClearLogsCalls++;
            return Task.FromResult(true);
        }

        public int SyncClockCalls { get; private set; }
        public int UpsertUserCalls { get; private set; }
        public int DeleteUserCalls { get; private set; }
        public int ClearLogsCalls { get; private set; }
        public DeviceHealthSnapshot HealthToReturn { get; set; } = new()
        {
            FirmwareVersion = "ZKTeco-D35",
            SerialNumber = "SN-TEST-01",
            UserCount = 12,
            FaceCount = 12,
            LogCount = 100,
            LogCapacityMax = 100000,
            CheckedAtUtc = DateTime.UtcNow.ToString("O"),
        };

        public Task DisconnectAsync()
        {
            IsConnected = false;
            return Task.CompletedTask;
        }

        public ValueTask DisposeAsync() => ValueTask.CompletedTask;

        public void EmitRealtimeScan(AttendanceRecord record) =>
            RealtimeLogReceived?.Invoke(this, record);

        public void SimulateDisconnect(string reason = "Ağ koptu")
        {
            IsConnected = false;
            Disconnected?.Invoke(this, reason);
        }
    }

    private sealed class FakeCloudUploader : ICloudInboxUploader
    {
        public readonly List<BranchInboxPayload> UploadedPayloads = new();
        public BranchCommandEnvelope? PendingCommandsToReturn { get; set; }
        public int ClearCommandsCount { get; private set; }
        public bool FailNextUpload { get; set; }
        private int _remainingFailures;

        public void FailUploads(int count) => _remainingFailures = count;

        public Task<InboxUploadResult> UploadBranchInboxAsync(
            BridgeConfig config,
            BranchInboxPayload payload,
            CancellationToken ct = default)
        {
            if (FailNextUpload || _remainingFailures > 0)
            {
                if (_remainingFailures > 0) _remainingFailures--;
                return Task.FromResult(new InboxUploadResult(false, false, false, "test.enc", "İnternet yok"));
            }
            lock (UploadedPayloads)
            {
                UploadedPayloads.Add(payload);
            }
            return Task.FromResult(new InboxUploadResult(true, true, false, "hasibu_branch_inbox_devteysti_d35.enc", "OK"));
        }

        public Task<BranchCommandEnvelope?> FetchPendingCommandsAsync(
            BridgeConfig config,
            CancellationToken ct = default) =>
            Task.FromResult(PendingCommandsToReturn);

        public Task<bool> ClearPendingCommandsAsync(
            BridgeConfig config,
            CancellationToken ct = default)
        {
            ClearCommandsCount++;
            PendingCommandsToReturn = null;
            return Task.FromResult(true);
        }

        public void Dispose() { }
    }

    private static (string tempDir, BridgeConfig cfg, LocalInboxCache cache, RotatingFileLogger logger) CreateHarness(string slug = "devteysti_d35")
    {
        var dir = Path.Combine(Path.GetTempPath(), $"hasibu_bridge_test_{Guid.NewGuid():N}");
        Directory.CreateDirectory(dir);
        var cfg = new BridgeConfig
        {
            DeviceSlug = slug,
            BranchId = 38,
            BranchCode = "DEVTEYSTI",
            BranchName = "Şube Devteyşti",
            TerminalIp = "127.0.0.1",
            DebounceSeconds = 1,
            CatchUpPollMinutes = 1,
            KeepAliveSeconds = 5,
        };
        var cache = new LocalInboxCache(slug, dir);
        var logger = new RotatingFileLogger(Path.Combine(dir, "logs"));
        return (dir, cfg, cache, logger);
    }

    [Fact]
    public async Task RealtimeScans_BatchIntoDebouncedUploadAndRetryAfterOfflineFailure()
    {
        var (dir, cfg, cache, logger) = CreateHarness();
        try
        {
            var terminal = new FakeTerminalClient();
            var uploader = new FakeCloudUploader();
            await using var service = new BranchBridgeService(
                cfg,
                terminal,
                uploader,
                cache,
                logger,
                debounceDelay: TimeSpan.FromMilliseconds(60),
                keepAliveInterval: TimeSpan.FromSeconds(5),
                catchUpInterval: TimeSpan.FromSeconds(10),
                offlineRetryInterval: TimeSpan.FromMilliseconds(90),
                reconnectBackoffs: new[] { TimeSpan.FromMilliseconds(30) });

            using var cts = new CancellationTokenSource();
            var loopTask = service.RunLoopAsync(cts.Token);

            // Bağlantı kurulana kadar bekle
            await WaitUntilAsync(() => terminal.IsConnected, TimeSpan.FromSeconds(2));

            // 1. Seri halde 3 yüz okutma -> debounce ile tek pakette birleşmeli
            terminal.EmitRealtimeScan(new AttendanceRecord { Id = "38_00101_20261122_0900", CardNo = "00101", BranchId = 38, Timestamp = "2026-11-22T09:00:05.000", IsCheckIn = true });
            terminal.EmitRealtimeScan(new AttendanceRecord { Id = "38_00102_20261122_0900", CardNo = "00102", BranchId = 38, Timestamp = "2026-11-22T09:00:12.000", IsCheckIn = true });
            terminal.EmitRealtimeScan(new AttendanceRecord { Id = "38_00103_20261122_0901", CardNo = "00103", BranchId = 38, Timestamp = "2026-11-22T09:01:02.000", IsCheckIn = true });

            await WaitUntilAsync(() => uploader.UploadedPayloads.Count >= 1, TimeSpan.FromSeconds(2));
            Assert.Single(uploader.UploadedPayloads);
            Assert.Equal(3, uploader.UploadedPayloads[0].AttendanceLogs.Count);
            Assert.False(cache.PendingUpload);

            // 2. İnternet kesikken yeni okutma -> ilk yükleme başarısız, retry döngüsü kurtarmalı
            uploader.FailUploads(1);
            terminal.EmitRealtimeScan(new AttendanceRecord { Id = "38_00104_20261122_0905", CardNo = "00104", BranchId = 38, Timestamp = "2026-11-22T09:05:00.000", IsCheckIn = true });

            await WaitUntilAsync(() => uploader.UploadedPayloads.Count >= 2, TimeSpan.FromSeconds(3));
            Assert.Equal(4, uploader.UploadedPayloads.Last().AttendanceLogs.Count);
            Assert.False(cache.PendingUpload);

            // 3. Terminal soketi koparsa yeniden bağlanıp kopma sırasındaki kayıtları yakalamalı
            terminal.LogsToReturn.Add(new AttendanceRecord { Id = "38_00105_20261122_0910", CardNo = "00105", BranchId = 38, Timestamp = "2026-11-22T09:10:00.000", IsCheckIn = true });
            terminal.SimulateDisconnect();

            await WaitUntilAsync(() => terminal.ConnectCount >= 2 && uploader.UploadedPayloads.Count >= 3, TimeSpan.FromSeconds(3));
            Assert.Equal(5, uploader.UploadedPayloads.Last().AttendanceLogs.Count);

            cts.Cancel();
            await loopTask;
        }
        finally
        {
            try { Directory.Delete(dir, recursive: true); } catch { }
        }
    }

    private static async Task WaitUntilAsync(Func<bool> predicate, TimeSpan timeout)
    {
        var deadline = DateTime.UtcNow + timeout;
        while (!predicate() && DateTime.UtcNow < deadline)
        {
            await Task.Delay(15);
        }
    }

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern Microsoft.Win32.SafeHandles.SafeFileHandle CreateFileW(
        string lpFileName,
        uint dwDesiredAccess,
        uint dwShareMode,
        IntPtr lpSecurityAttributes,
        uint dwCreationDisposition,
        uint dwFlagsAndAttributes,
        IntPtr hTemplateFile);

    [Fact]
    public void WindowsStartupManager_RemovesZoneIdentifierAndStagesCleanLocalExecutable()
    {
        var tempRoot = Path.Combine(Path.GetTempPath(), $"hasibu_motw_test_{Guid.NewGuid():N}");
        var srcDir = Path.Combine(tempRoot, "src");
        var dstDir = Path.Combine(tempRoot, "dst");
        Directory.CreateDirectory(srcDir);
        try
        {
            var srcExe = Path.Combine(srcDir, "HasibuBranchBridge.exe");
            File.WriteAllBytes(srcExe, new byte[] { 0x4D, 0x5A, 0x90, 0x00 });

            using (var handle = CreateFileW(
                $"{srcExe}:Zone.Identifier",
                0x40000000u,
                0u,
                IntPtr.Zero,
                2u,
                0x80u,
                IntPtr.Zero))
            {
                Assert.False(handle.IsInvalid);
                using var stream = new FileStream(handle, FileAccess.Write);
                var zoneBytes = Encoding.ASCII.GetBytes("[ZoneTransfer]\r\nZoneId=3\r\n");
                stream.Write(zoneBytes, 0, zoneBytes.Length);
            }

            Assert.True(WindowsStartupManager.HasMarkOfTheWeb(srcExe));

            var stagedExe = WindowsStartupManager.StageLocalExecutable(srcExe, dstDir);

            Assert.True(File.Exists(stagedExe));
            Assert.False(WindowsStartupManager.HasMarkOfTheWeb(srcExe));
            Assert.False(WindowsStartupManager.HasMarkOfTheWeb(stagedExe));
        }
        finally
        {
            try { Directory.Delete(tempRoot, recursive: true); } catch { }
        }
    }

    [Fact]
    public async Task RealtimeScan_ForUnknownCard_FetchesUserDirectoryBeforeUploading()
    {
        var (dir, cfg, cache, logger) = CreateHarness("merkez_d35");
        try
        {
            var terminal = new FakeTerminalClient();
            var uploader = new FakeCloudUploader();
            await using var service = new BranchBridgeService(
                cfg,
                terminal,
                uploader,
                cache,
                logger,
                debounceDelay: TimeSpan.FromMilliseconds(60),
                keepAliveInterval: TimeSpan.FromSeconds(5),
                catchUpInterval: TimeSpan.FromMinutes(10),
                offlineRetryInterval: TimeSpan.FromSeconds(10),
                reconnectBackoffs: new[] { TimeSpan.FromMilliseconds(30) });

            using var cts = new CancellationTokenSource();
            var loopTask = service.RunLoopAsync(cts.Token);

            await WaitUntilAsync(() => terminal.IsConnected, TimeSpan.FromSeconds(2));

            // İlk bağlantıdan sonra yeni kayıtlı kişi yüz okutma cihazına eklendi
            terminal.UsersToReturn.Add(new DeviceUserRecord
            {
                CardNo = "00777",
                FullName = "MEHMET FETHIOGLU",
            });
            terminal.EmitRealtimeScan(new AttendanceRecord
            {
                Id = "38_00777_20261124_0845",
                CardNo = "00777",
                BranchId = 38,
                Timestamp = "2026-11-24T08:45:00.000",
                IsCheckIn = true,
            });

            await WaitUntilAsync(() => uploader.UploadedPayloads.Count >= 1, TimeSpan.FromSeconds(3));
            Assert.Single(uploader.UploadedPayloads);
            var uploaded = uploader.UploadedPayloads[0];
            Assert.Contains(uploaded.AttendanceLogs, l => l.CardNo == "00777");
            Assert.Contains(uploaded.DeviceUsers, u => u.CardNo == "00777" && u.FullName == "MEHMET FETHIOGLU");

            cts.Cancel();
            await loopTask;
        }
        finally
        {
            try { Directory.Delete(dir, recursive: true); } catch { }
        }
    }

    [Fact]
    public void LocalInboxCache_HasKnownRealUser_IgnoresPlaceholders()
    {
        var (dir, _, cache, _) = CreateHarness("cache_user_test");
        try
        {
            Assert.False(cache.HasKnownRealUser("00101"));

            cache.MergeUsers(new[]
            {
                new DeviceUserRecord { CardNo = "101", FullName = "PERSONEL #00101" },
                new DeviceUserRecord { CardNo = "102", FullName = "AYŞE YILMAZ" },
            });

            Assert.False(cache.HasKnownRealUser("101"));
            Assert.False(cache.HasKnownRealUser("00101"));
            Assert.True(cache.HasKnownRealUser("102"));
            Assert.True(cache.HasKnownRealUser("00102"));
        }
        finally
        {
            try { Directory.Delete(dir, recursive: true); } catch { }
        }
    }

    [Fact]
    public void WindowsStartupManager_GetInstanceMutexName_NormalizesSlug()
    {
        var mutexA = WindowsStartupManager.GetInstanceMutexName("Şube Devteyşti / D35");
        var mutexB = WindowsStartupManager.GetInstanceMutexName("sube_devteysti_d35");
        Assert.Equal(mutexB, mutexA);
        Assert.StartsWith(@"Local\HasibuBranchBridge_", mutexA, StringComparison.Ordinal);
    }

    [Fact]
    public void WindowsStartupManager_StageLocalExecutable_OverwritesExistingBinaryWhenStopRunningTargetEnabled()
    {
        var tempRoot = Path.Combine(Path.GetTempPath(), $"hasibu_stage_overwrite_{Guid.NewGuid():N}");
        var srcDir = Path.Combine(tempRoot, "src");
        var dstDir = Path.Combine(tempRoot, "dst");
        Directory.CreateDirectory(srcDir);
        Directory.CreateDirectory(dstDir);
        try
        {
            var srcExe = Path.Combine(srcDir, "HasibuBranchBridge.exe");
            var existingTarget = Path.Combine(dstDir, "HasibuBranchBridge.exe");
            File.WriteAllBytes(existingTarget, new byte[] { 0x01, 0x02 });
            File.WriteAllBytes(srcExe, new byte[] { 0x4D, 0x5A, 0x90, 0x00, 0xFF });

            var staged = WindowsStartupManager.StageLocalExecutable(srcExe, dstDir, stopRunningTarget: true);

            Assert.Equal(Path.GetFullPath(existingTarget), Path.GetFullPath(staged));
            Assert.Equal(new byte[] { 0x4D, 0x5A, 0x90, 0x00, 0xFF }, File.ReadAllBytes(staged));
        }
        finally
        {
            try { Directory.Delete(tempRoot, recursive: true); } catch { }
        }
    }

    [Fact]
    public void BridgeConfig_HasGenericNonFactoryDefaults()
    {
        var cfg = new BridgeConfig();
        Assert.Equal("sube_terminal", cfg.DeviceSlug);
        Assert.Equal(string.Empty, cfg.TerminalIp);
        Assert.Equal(0, cfg.CommKey);
        Assert.DoesNotContain("Terazi", cfg.DeviceName, StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task BranchCommandProcessor_EnforcesReplayAndExpiry_AndExecutesValidCommands()
    {
        var processor = new BranchCommandProcessor();
        var terminal = new FakeTerminalClient();
        await terminal.ConnectAsync();

        var now = new DateTime(2026, 12, 7, 10, 0, 0, DateTimeKind.Utc);
        var env = new BranchCommandEnvelope
        {
            DeviceSlug = "sube_a",
            Commands = new List<BranchCommandItem>
            {
                new() { CommandId = "cmd-1", Action = "sync_clock", ExpiresAtUtc = now.AddHours(1).ToString("O") },
                new() { CommandId = "cmd-1", Action = "sync_clock", ExpiresAtUtc = now.AddHours(1).ToString("O") },
                new() { CommandId = "cmd-exp", Action = "health_check", ExpiresAtUtc = now.AddMinutes(-5).ToString("O") },
                new() { CommandId = "cmd-2", Action = "health_check", ExpiresAtUtc = now.AddHours(1).ToString("O") },
            },
        };

        var results = await processor.ProcessCommandsAsync(env, terminal, nowUtc: now);
        Assert.Equal(4, results.Count);
        Assert.True(results[0].Success);
        Assert.False(results[1].Success);
        Assert.Contains("replay", results[1].Message, StringComparison.OrdinalIgnoreCase);
        Assert.False(results[2].Success);
        Assert.Contains("süresi", results[2].Message, StringComparison.OrdinalIgnoreCase);
        Assert.True(results[3].Success);
        Assert.NotNull(results[3].DeviceHealth);
        Assert.Equal(1, terminal.SyncClockCalls);
    }

    [Fact]
    public async Task BranchBridgeService_RunOnce_ExecutesPendingCommandsAndReportsHealth()
    {
        var (dir, cfg, cache, logger) = CreateHarness("cmd_bridge_test");
        try
        {
            var terminal = new FakeTerminalClient();
            await terminal.ConnectAsync();
            var uploader = new FakeCloudUploader
            {
                PendingCommandsToReturn = new BranchCommandEnvelope
                {
                    DeviceSlug = cfg.DeviceSlug,
                    Commands = new List<BranchCommandItem>
                    {
                        new()
                        {
                            CommandId = "remote-sync-1",
                            Action = "sync_clock",
                            ExpiresAtUtc = DateTime.UtcNow.AddHours(1).ToString("O"),
                        },
                    },
                },
            };

            await using var service = new BranchBridgeService(cfg, terminal, uploader, cache, logger);
            var (terminalOk, _, _, upload) = await service.RunOnceAsync(forceUpload: true);

            Assert.True(terminalOk);
            Assert.True(upload.Success);
            Assert.Equal(1, terminal.SyncClockCalls);
            Assert.Equal(1, uploader.ClearCommandsCount);
            Assert.Single(uploader.UploadedPayloads);
            Assert.NotNull(uploader.UploadedPayloads[0].DeviceHealth);
            Assert.Single(uploader.UploadedPayloads[0].CommandResults);
            Assert.True(uploader.UploadedPayloads[0].CommandResults[0].Success);
        }
        finally
        {
            try { Directory.Delete(dir, recursive: true); } catch { }
        }
    }
}
