using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize;

/// <summary>
/// Оновлює базову погоду, застосовує сезонні правила й публікує готовий стан FiveM.
/// </summary>
internal sealed class WeatherCurrentSynchronizeUseCase(
	IWeatherCurrentRepository weatherCurrentRepository,
	WeatherSeasonalPolicy weatherSeasonalPolicy,
	EventPublisher eventPublisher)
{
	private const int MaximumAttempts = 3;
	private static readonly TimeSpan[] RetryDelays =
	[
		TimeSpan.FromSeconds(2),
		TimeSpan.FromSeconds(5)
	];

	public async Task<WeatherCurrent?> ExecuteAsync(
		CancellationToken cancellationToken = default)
	{
		WeatherCurrent? previous = await weatherCurrentRepository.FindAsync(cancellationToken);
		WeatherCurrent comparisonBaseline = previous
			?? CreateFallbackCurrent();

		WeatherCurrentObservation observation = await GetCurrentWithRetryAsync(cancellationToken);

		WeatherCurrent current = weatherSeasonalPolicy.Apply(
			observation,
			WeatherCurrent.CreateFrom(observation));

		if (!HasMeaningfulChanges(comparisonBaseline, current))
		{
			await weatherCurrentRepository.StoreAsync(
				current,
				cancellationToken);
			return null;
		}

		_ = await eventPublisher.PublishAsync(
			new WeatherCurrentUpdatedEvent
			{
				Current = current
			},
			cancellationToken: cancellationToken);

		await weatherCurrentRepository.StoreAsync(
			current,
			cancellationToken);

		return current;
	}

	private WeatherCurrent CreateFallbackCurrent()
	{
		WeatherCurrentObservation observation = WeatherCurrentObservation.CreateFallback();
		return weatherSeasonalPolicy.Apply(
			observation,
			WeatherCurrent.CreateFrom(observation));
	}

	private async Task<WeatherCurrentObservation> GetCurrentWithRetryAsync(
		CancellationToken cancellationToken)
	{
		for (var attempt = 1; attempt <= MaximumAttempts; attempt++)
		{
			try
			{
				return await weatherCurrentRepository.GetCurrentObservationAsync(cancellationToken);
			}
			catch (WeatherApiException exception) when (
				exception.IsTransient
				&& attempt < MaximumAttempts)
			{
				TimeSpan delay = GetRetryDelay(exception, attempt);
				await Task.Delay(delay, cancellationToken);
			}
		}

		throw new InvalidOperationException("WeatherAPI не повернув погодний профіль.");
	}

	private static TimeSpan GetRetryDelay(WeatherApiException exception, int attempt)
	{
		TimeSpan delay = exception.RetryAfter ?? RetryDelays[attempt - 1];
		return delay > TimeSpan.FromSeconds(30)
			? TimeSpan.FromSeconds(30)
			: delay;
	}

	private static bool HasMeaningfulChanges(
		WeatherCurrent previous,
		WeatherCurrent current)
	{
		return previous.WeatherType != current.WeatherType
			|| !AreClose(previous.SnowLevel, current.SnowLevel)
			|| previous.ForcePedFootstepsTracks != current.ForcePedFootstepsTracks
			|| previous.ForceVehicleTrails != current.ForceVehicleTrails
			|| !AreClose(previous.RainLevel, current.RainLevel)
			|| !AreClose(previous.CloudsAlpha, current.CloudsAlpha)
			|| !AreClose(previous.WindStrength, current.WindStrength)
			|| !AreClose(previous.WindSpeedMetersPerSecond, current.WindSpeedMetersPerSecond)
			|| !AreClose(previous.WindDirectionRadians, current.WindDirectionRadians)
			|| !AreClose(previous.DeepOceanScaler, current.DeepOceanScaler)
			|| !AreClose(previous.TemperatureCelsius, current.TemperatureCelsius)
			|| !AreClose(previous.FeelsLikeCelsius, current.FeelsLikeCelsius);
	}

	private static bool AreClose(double left, double right)
	{
		return Math.Abs(left - right) < 0.01d;
	}
}
