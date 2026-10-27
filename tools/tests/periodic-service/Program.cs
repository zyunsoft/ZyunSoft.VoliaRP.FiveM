using Microsoft.Extensions.Hosting;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.BackgroundServices;

var service = new Probe();
await service.StartAsync(CancellationToken.None);
await Task.Delay(50);
Assert(service.Count == 0, "Перша ітерація має чекати інтервал.");
await Task.Delay(130);
Assert(service.Count == 1, "Ітерація запускається після інтервалу.");
await service.StopAsync(CancellationToken.None);
var restarted = new Probe();
await restarted.StartAsync(CancellationToken.None);
await Task.Delay(50);
Assert(restarted.Count == 0, "Рестарт не повинен запускати опитування одразу.");
await restarted.StopAsync(CancellationToken.None);
Console.WriteLine("PASS: initial interval, restart delay and cancellation");

static void Assert(bool value, string message) { if (!value) throw new InvalidOperationException(message); }
sealed class Probe() : PeriodicBackgroundService(TimeSpan.FromMilliseconds(100))
{
    public int Count;
    protected override Task ExecuteAsync(CancellationToken stoppingToken) => RunPeriodicallyAsync(stoppingToken);
    protected override Task ExecuteIterationAsync(CancellationToken cancellationToken) { Interlocked.Increment(ref Count); return Task.CompletedTask; }
}
