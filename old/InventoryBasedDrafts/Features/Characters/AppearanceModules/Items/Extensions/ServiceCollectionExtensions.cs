using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Extensions;

/// <summary>
/// Реєструє типи предметів та інвентарі зовнішності персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		InventoryItemType hair = new(InventoryCodeValues.Items.CharacterAppearance.Hair);
		InventoryItemType eyebrow = new(InventoryCodeValues.Items.CharacterAppearance.Eyebrow);
		InventoryItemType beard = new(InventoryCodeValues.Items.CharacterAppearance.Beard);
		InventoryItemType makeup = new(InventoryCodeValues.Items.CharacterAppearance.Makeup);
		InventoryItemType blush = new(InventoryCodeValues.Items.CharacterAppearance.Blush);
		InventoryItemType lipstick = new(InventoryCodeValues.Items.CharacterAppearance.Lipstick);
		InventoryItemType tattoo = new(InventoryCodeValues.Items.CharacterAppearance.Tattoo);
		InventoryItemType[] appearanceItemTypes = [hair, eyebrow, beard, makeup, blush, lipstick, tattoo];
		InventoryOwnerType characterOwner = new(InventoryCodeValues.Owners.Character);

		return services
			.AddInventoryItemType(hair)
			.AddInventoryItemType(eyebrow)
			.AddInventoryItemType(beard)
			.AddInventoryItemType(makeup)
			.AddInventoryItemType(blush)
			.AddInventoryItemType(lipstick)
			.AddInventoryItemType(tattoo)
			.AddInventoryDefinition(new InventoryDefinition(
				characterOwner,
				new(InventoryCodeValues.CharacterInventories.AppearanceStorage),
				allowedItemTypes: appearanceItemTypes))
			.AddInventoryDefinition(new InventoryDefinition(
				characterOwner,
				new(InventoryCodeValues.CharacterInventories.Appearance),
				slots:
				[
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Hair), hair),
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Beard), beard),
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Eyebrow), eyebrow),
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Makeup), makeup),
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Blush), blush),
					new InventorySlotDefinition(
						new(InventoryCodeValues.CharacterInventories.AppearanceSlots.Lipstick), lipstick)
				]))
			.AddInventoryDefinition(new InventoryDefinition(
				characterOwner,
				new(InventoryCodeValues.CharacterInventories.Tattoos),
				allowedItemTypes: [tattoo]))
			.AddPersistence()
			.AddPolicies()
			.AddOperations();
	}
}
