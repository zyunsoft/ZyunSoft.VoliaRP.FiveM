namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather;

/// <summary>
/// Читає останній погодний профіль для зовнішніх споживачів фічі.
/// </summary>
public interface IWeatherSnapshotReader
{
	Task<WeatherProfile?> GetCurrentAsync(CancellationToken cancellationToken = default);
}
