using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current;

/// <summary>
/// Повертає кешовану погоду або створює сезонно оброблений резервний профіль.
/// </summary>
public sealed class WeatherCurrentResolver
{
	private readonly IWeatherCurrentRepository weatherCurrentRepository;
	private readonly WeatherSeasonalPolicy weatherSeasonalPolicy;

	internal WeatherCurrentResolver(
		IWeatherCurrentRepository weatherCurrentRepository,
		WeatherSeasonalPolicy weatherSeasonalPolicy)
	{
		this.weatherCurrentRepository = weatherCurrentRepository;
		this.weatherSeasonalPolicy = weatherSeasonalPolicy;
	}

	public async Task<WeatherCurrent> ResolveAsync(CancellationToken cancellationToken = default)
	{
		WeatherCurrent? current = await weatherCurrentRepository.FindAsync(cancellationToken);
		if (current is not null)
		{
			return current;
		}

		WeatherCurrentObservation fallback = WeatherCurrentObservation.CreateFallback();
		return weatherSeasonalPolicy.Apply(fallback, WeatherCurrent.CreateFrom(fallback));
	}
}
