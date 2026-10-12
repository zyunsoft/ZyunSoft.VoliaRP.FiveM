using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Extensions;

/// <summary>Реєструє операції аутфітів персонажа.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOutfits(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddEquip();
	}
}
