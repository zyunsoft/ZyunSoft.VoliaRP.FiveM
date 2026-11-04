using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Реєструє залежності feature-layer.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі feature-залежності до контейнера.
	/// </summary>
	internal static IServiceCollection AddFeatures(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCore(configuration)
			.AddCountries(configuration)
			.AddClothing()
			.AddLenses()
			.AddCharacters()
			.AddDamageHistory(configuration)
			.AddUsers()
			.AddWeather(configuration)
			.AddAirAlerts(configuration);
	}
}
