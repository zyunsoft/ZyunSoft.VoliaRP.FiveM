using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Extensions;

/// <summary>Прокидає реєстрацію підмодулів фічі одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddItems();
	}
}
