using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

/// <summary>
/// Підключає HTTP-конвеєр presentation-рівня Service.
/// </summary>
internal static class ApplicationBuilderExtensions
{
	/// <summary>
	/// Підключає локалізацію, статичні файли, власні middleware та авторизацію у визначеному порядку.
	/// </summary>
	internal static IApplicationBuilder UsePresentation(this IApplicationBuilder application, RequestLocalizationOptions localizationOptions)
	{
		ArgumentNullException.ThrowIfNull(application);
		ArgumentNullException.ThrowIfNull(localizationOptions);

		return application
			.UseRequestLocalization(localizationOptions)
			.UseStaticFiles()
			.UseServiceMiddlewares()
			.UseAuthentication()
			.UseAuthorization();
	}
}
