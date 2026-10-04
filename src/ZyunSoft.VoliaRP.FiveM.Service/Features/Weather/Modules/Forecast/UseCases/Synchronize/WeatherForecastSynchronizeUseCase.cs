using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.UseCases.Synchronize;

/// <summary>
/// Отримує прогноз погоди та оновлює його кеш.
/// </summary>
internal sealed class WeatherForecastSynchronizeUseCase(
	IWeatherForecastRepository weatherForecastRepository,
	EventPublisher eventPublisher)
{
	private const int MaximumAttempts = 3;
	private static readonly TimeSpan[] RetryDelays =
	[
		TimeSpan.FromSeconds(2),
		TimeSpan.FromSeconds(5)
	];

	public async Task<WeatherForecast?> ExecuteAsync(CancellationToken cancellationToken = default)
	{
		WeatherForecast forecast = await GetForecastWithRetryAsync(cancellationToken);
		WeatherForecast? previous = await weatherForecastRepository.FindAsync(cancellationToken);

		if (!HasMeaningfulChanges(previous, forecast))
		{
			await weatherForecastRepository.StoreAsync(
				forecast,
				cancellationToken);
			return null;
		}

		_ = await eventPublisher.PublishAsync(
			new WeatherForecastUpdatedEvent
			{
				Forecast = forecast
			},
			cancellationToken: cancellationToken);

		await weatherForecastRepository.StoreAsync(
			forecast,
			cancellationToken);

		return forecast;
	}

	private async Task<WeatherForecast> GetForecastWithRetryAsync(CancellationToken cancellationToken)
	{
		for (var attempt = 1; attempt <= MaximumAttempts; attempt++)
		{
			try
			{
				return await weatherForecastRepository.FetchLatestAsync(cancellationToken);
			}
			catch (WeatherApiException exception) when (
				exception.IsTransient
				&& attempt < MaximumAttempts)
			{
				TimeSpan delay = GetRetryDelay(exception, attempt);
				await Task.Delay(delay, cancellationToken);
			}
		}

		throw new InvalidOperationException("WeatherAPI не повернув прогноз погоди.");
	}

	private static TimeSpan GetRetryDelay(WeatherApiException exception, int attempt)
	{
		TimeSpan delay = exception.RetryAfter ?? RetryDelays[attempt - 1];
		return delay > TimeSpan.FromSeconds(30)
			? TimeSpan.FromSeconds(30)
			: delay;
	}

	private static bool HasMeaningfulChanges(
		WeatherForecast? previous,
		WeatherForecast current)
	{
		if (previous is null
			|| previous.Days.Count != current.Days.Count)
		{
			return true;
		}

		for (var index = 0; index < current.Days.Count; index++)
		{
			WeatherForecastDay previousDay = previous.Days[index];
			WeatherForecastDay currentDay = current.Days[index];

			if (previousDay.Date != currentDay.Date
				|| previousDay.WeatherType != currentDay.WeatherType
				|| Math.Abs(previousDay.MinimumTemperatureCelsius - currentDay.MinimumTemperatureCelsius) >= 0.01d
				|| Math.Abs(previousDay.MaximumTemperatureCelsius - currentDay.MaximumTemperatureCelsius) >= 0.01d)
			{
				return true;
			}
		}

		return false;
	}
}
