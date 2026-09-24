using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;

/// <summary>
/// Підключає web-поведінку feature-layer.
/// </summary>
internal static class WebApplicationExtensions
{
	internal static WebApplication UseFeatures(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		return application.UseCountries();
	}
}
