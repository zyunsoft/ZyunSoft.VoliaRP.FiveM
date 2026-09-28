using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

/// <summary>
/// Нормалізовані базові дані погоди для внутрішніх розрахунків.
/// </summary>
internal sealed record WeatherCurrentObservation
{
	/// <summary>
	/// Створює базове спостереження, коли ще немає актуальних погодних даних.
	/// </summary>
	public static WeatherCurrentObservation CreateFallback()
	{
		return new WeatherCurrentObservation
		{
			WeatherType = WeatherPreset.ExtraSunny,
			PrecipitationType = WeatherPrecipitationType.None,
			RainLevel = 0d,
			CloudCover = 0d,
			WindSpeedKilometersPerHour = 0d,
			WindDirectionDegrees = 0d,
			TemperatureCelsius = 20d,
			FeelsLikeCelsius = 20d
		};
	}

	/// <summary>
	/// Отримує або задає нормалізований пресет погоди для FiveM.
	/// </summary>
	public WeatherPreset WeatherType { get; init; }

	/// <summary>
	/// Отримує або задає нормалізований тип опадів.
	/// </summary>
	public WeatherPrecipitationType PrecipitationType { get; init; }

	/// <summary>
	/// Отримує або задає нормалізовану інтенсивність дощу від нуля до одиниці.
	/// </summary>
	public double RainLevel { get; init; }

	/// <summary>
	/// Отримує або задає кількість хмар у діапазоні від нуля до одиниці.
	/// </summary>
	public double CloudCover { get; init; }

	/// <summary>
	/// Отримує або задає швидкість вітру у кілометрах за годину.
	/// </summary>
	public double WindSpeedKilometersPerHour { get; init; }

	/// <summary>
	/// Отримує або задає напрямок вітру у градусах.
	/// </summary>
	public double WindDirectionDegrees { get; init; }

	/// <summary>
	/// Отримує або задає температуру повітря у градусах Цельсія.
	/// </summary>
	public double TemperatureCelsius { get; init; }

	/// <summary>
	/// Отримує або задає температуру відчуття у градусах Цельсія.
	/// </summary>
	public double FeelsLikeCelsius { get; init; }
}
