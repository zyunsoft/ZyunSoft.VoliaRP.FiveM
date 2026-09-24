namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current;

/// <summary>
/// Читає останню поточну погоду для зовнішніх споживачів модуля.
/// </summary>
public interface IWeatherCurrentRepository
{
	Task<WeatherCurrent?> FindAsync(CancellationToken cancellationToken = default);
}
