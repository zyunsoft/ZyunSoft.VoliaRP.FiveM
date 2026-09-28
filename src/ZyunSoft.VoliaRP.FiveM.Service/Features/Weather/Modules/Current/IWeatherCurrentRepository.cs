using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current;

/// <summary>
/// Отримує спостереження поточної погоди та працює зі збереженим погодним агрегатом.
/// </summary>
internal interface IWeatherCurrentRepository
{
	/// <summary>
	/// Отримує та нормалізує спостереження поточної погоди від зовнішнього джерела.
	/// </summary>
	Task<WeatherCurrentObservation> GetCurrentObservationAsync(
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить останній готовий профіль поточної погоди.
	/// </summary>
	Task<WeatherCurrent?> FindAsync(CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає готовий профіль поточної погоди.
	/// </summary>
	Task StoreAsync(WeatherCurrent current, CancellationToken cancellationToken = default);
}
