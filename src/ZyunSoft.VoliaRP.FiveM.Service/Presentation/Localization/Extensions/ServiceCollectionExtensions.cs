using System.Globalization;

using Microsoft.AspNetCore.Localization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Localization.Extensions;

/// <summary>
/// Реєструє залежності локалізації Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string DefaultLanguage = "uk";

	internal static IServiceCollection AddLocalizationDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		string[] supportedCultures = [DefaultLanguage, "en"];
		CultureInfo[] cultures = [.. supportedCultures.Select(static culture => new CultureInfo(culture))];

		_ = services.AddLocalization();
		_ = services.Configure<RequestLocalizationOptions>(options =>
		{
			_ = options.SetDefaultCulture(DefaultLanguage)
				.AddSupportedCultures(supportedCultures)
				.AddSupportedUICultures(supportedCultures);

			options.DefaultRequestCulture = new(DefaultLanguage);
			options.SupportedCultures = cultures;
			options.SupportedUICultures = cultures;
			options.FallBackToParentCultures = true;
			options.FallBackToParentUICultures = true;
			options.RequestCultureProviders =
			[
				new CookieRequestCultureProvider(),
				new AcceptLanguageHeaderRequestCultureProvider()
			];
		});

		return services;
	}
}
