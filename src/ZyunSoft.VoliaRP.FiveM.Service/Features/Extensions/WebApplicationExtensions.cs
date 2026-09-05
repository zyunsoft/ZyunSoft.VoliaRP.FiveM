using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Компонує presentation-підключення feature-рівня.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseFeatures(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseCountryAccess();
	}
}
