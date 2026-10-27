using System.Net;
using System.Text.Json;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Klimenko;

var checks = new (string? Region, string?[] Districts, string Expected)[]
{
	(null, ["red", null, "red"], "red"),
	(null, ["yellow", null], "yellow"),
	("yellow", ["red"], "red"),
	("red", ["yellow", null], "red"),
	(null, [null, null], "none"),
	(null, [], "none"),
};

foreach (var check in checks)
{
	var districts = check.Districts.Select((status, index) => (status, index))
		.ToDictionary(item => $"Район {item.index}", item => new { alert_level = item.status });
	var payload = JsonSerializer.Serialize(new
	{
		raw = new Dictionary<string, object>
		{
			["Сумська область"] = new { alert_level = check.Region, districts },
			["Інша область"] = new { alert_level = (string?)null, districts = new Dictionary<string, object>() },
		},
	});
	using var http = new HttpClient(new FixtureHandler(payload)) { BaseAddress = new Uri("https://fixture.invalid/") };
	var provider = new KlimenkoClient(http);
	var locations = await provider.FetchAsync();
	Assert(locations.Single(location => location.Name == "Сумська область").AlertType == check.Expected,
		"Область має враховувати найвищий рівень серед власної тривоги та районів.");
	Assert(locations.Single(location => location.Name == "Інша область").AlertType == "none",
		"Тривоги районів не повинні впливати на іншу область.");
	for (var index = 0; index < check.Districts.Length; index++)
	{
		Assert(locations.Single(location => location.Name == $"Сумська область / Район {index}").AlertType
			== (check.Districts[index] ?? "none"), "Власний статус району має зберігатися.");
	}
}

Console.WriteLine($"PASS: {checks.Length} air-alert region/district aggregation scenarios");

static void Assert(bool condition, string message)
{
	if (!condition) throw new InvalidOperationException(message);
}

sealed class FixtureHandler(string payload) : HttpMessageHandler
{
	protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
		=> Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(payload) });
}
