using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.EquippedItems.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Equip.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Unequip.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Extensions;

/// <summary>
/// Реєструє операції фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddCreate()
			.AddCharacterBackpacks()
			.AddEquippedItems()
			.AddOutfits()
			.AddEquipLens()
			.AddUnequipLens();
	}
}
