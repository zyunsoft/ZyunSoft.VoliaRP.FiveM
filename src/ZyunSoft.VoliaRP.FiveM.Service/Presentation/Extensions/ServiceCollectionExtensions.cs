using Vite.AspNetCore;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Localization.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

/// <summary>
/// Реєструє всі залежності presentation-рівня Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає HTTP API, Razor Pages, UI та пов'язані presentation-залежності.
	/// </summary>
	internal static IServiceCollection AddPresentationDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddRazorPages()
			.AddRazorPagesOptions(options => options.RootDirectory = "/Presentation/Razor/Pages");
		_ = services.AddControllers();
		_ = services.AddProblemDetails();
		_ = services.AddExceptionHandler<ServiceExceptionHandler>();
		_ = services.AddViteServices(options => options.Manifest = "manifest.json");

		return services
			.AddAuthenticationDependencies(configuration)
			.AddLocalizationDependencies();
	}
}
