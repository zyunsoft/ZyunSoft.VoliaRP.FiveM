using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Extensions;

/// <summary>
/// Налаштовує HTTP-застосунок Service.
/// </summary>
internal static class WebApplicationExtensions
{
	/// <summary>
	/// Підключає HTTP-конвеєр і маршрути Service.
	/// </summary>
	internal static WebApplication ConfigureServiceApplication(this WebApplication application)
	{
		ArgumentNullException.ThrowIfNull(application);

		IOptions<RequestLocalizationOptions> localizationOptions =
			application.Services.GetRequiredService<IOptions<RequestLocalizationOptions>>();

		_ = application.UseForwardedHeaders();
		_ = application.UseExceptionHandler();
		_ = application.UseRouting();
		_ = application.UseFeatures();
		_ = application.UseWorkflows();
		_ = application.UsePresentation(localizationOptions.Value);
		_ = application.MapServiceHealthChecks(application.Environment);
		_ = application.MapControllers();
		_ = application.MapRazorPages();

		return application;
	}
}
