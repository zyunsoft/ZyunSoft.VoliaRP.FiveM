using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.UpperBody.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.UpperBody.Extensions;

/// <summary>Реєструє модуль категорії верхній одяг.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUpperBody(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
