using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.Extensions;

/// <summary>
/// Реєструє правила інвентаря персонажів користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacters(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddInventoryDefinition(new InventoryDefinition(
				new(InventoryCodeValues.Owners.User),
				new(InventoryCodeValues.UserCharacters.Inventory),
				slots:
				[
					new InventorySlotDefinition(
						new InventorySlot(InventoryCodeValues.UserCharacters.Slots.First),
						new InventoryItemType(InventoryCodeValues.Items.Character)),
					new InventorySlotDefinition(
						new InventorySlot(InventoryCodeValues.UserCharacters.Slots.Second),
						new InventoryItemType(InventoryCodeValues.Items.Character)),
					new InventorySlotDefinition(
						new InventorySlot(InventoryCodeValues.UserCharacters.Slots.Third),
						new InventoryItemType(InventoryCodeValues.Items.Character))
				]))
			.AddUseCases();
	}
}
