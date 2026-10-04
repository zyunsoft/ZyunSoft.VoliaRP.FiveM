using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Ears.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Ears.Extensions;

/// <summary>Реєструє модуль категорії сережки.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEars(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
