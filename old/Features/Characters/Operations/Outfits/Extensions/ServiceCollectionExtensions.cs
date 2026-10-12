using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Unequip.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Extensions;

/// <summary>
/// Реєструє операції взаємодії персонажа з outfit-ами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOutfits(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddEquip()
			.AddUnequip();
	}
}
