using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Outfits.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Extensions;

/// <summary>Прокидає реєстрацію операцій фічі одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddOutfits();
	}
}
