using Microsoft.AspNetCore.HttpOverrides;

using Vite.AspNetCore;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

using LocalizationServiceCollectionExtensions = ZyunSoft.VoliaRP.FiveM.Service.Presentation.Localization.Extensions.ServiceCollectionExtensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

/// <summary>
/// Реєструє всі залежності presentation-рівня Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає HTTP API, Razor Pages, UI та пов'язані presentation-залежності.
	/// </summary>
	internal static IServiceCollection AddPresentation(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddRazorPages()
			.AddRazorPagesOptions(options => options.RootDirectory = "/Presentation/Razor/Pages");
		_ = services.AddControllers()
			.AddConventions();
		_ = services.AddProblemDetails();
		_ = services.AddViteServices(options => options.Manifest = "manifest.json");
		_ = services.Configure<ForwardedHeadersOptions>(options =>
		{
			options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
			options.KnownIPNetworks.Clear();
			options.KnownProxies.Clear();
		});

		IServiceCollection localizedServices = LocalizationServiceCollectionExtensions.AddLocalization(
			services.AddAuthentication(configuration));

		return localizedServices.AddMiddlewares();
	}
}
