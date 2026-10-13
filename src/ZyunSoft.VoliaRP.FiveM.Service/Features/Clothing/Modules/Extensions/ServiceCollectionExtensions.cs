using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Extensions;

/// <summary>Прокидає реєстрацію підмодулів фічі одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddItems()
			.AddBackpacks()
			.AddOutfits();
	}
}
