using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.BodyArmor.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.BodyArmor.Extensions;

/// <summary>Реєструє модуль категорії бронежилет.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBodyArmor(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
