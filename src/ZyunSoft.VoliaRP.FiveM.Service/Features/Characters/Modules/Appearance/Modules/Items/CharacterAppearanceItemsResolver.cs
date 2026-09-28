using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;

/// <summary>
/// Збирає типізовані предмети зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemsResolver(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	CharacterAppearanceItemBeardResolver beardResolver,
	CharacterAppearanceItemBlushResolver blushResolver,
	CharacterAppearanceItemEyebrowResolver eyebrowResolver,
	CharacterAppearanceItemHairResolver hairResolver,
	CharacterAppearanceItemLipstickResolver lipstickResolver,
	CharacterAppearanceItemMakeupResolver makeupResolver,
	CharacterAppearanceItemTattooListResolver tattooListResolver,
	IUnitOfWork unitOfWork)
{
	public Task<CharacterAppearanceItems> ResolveAsync(
		ItemInstanceId characterId,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => ResolveItemsAsync(
				characterId,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<CharacterAppearanceItems> ResolveItemsAsync(
		ItemInstanceId characterId,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceInventory inventory = await appearanceInventoryResolver.ResolveAsync(
			characterId,
			createIfMissing: true,
			cancellationToken);

		CharacterAppearanceItemBeard beard = await beardResolver.ResolveAsync(inventory.Id, cancellationToken);
		CharacterAppearanceItemBlush blush = await blushResolver.ResolveAsync(inventory.Id, cancellationToken);
		CharacterAppearanceItemEyebrow eyebrow = await eyebrowResolver.ResolveAsync(inventory.Id, cancellationToken);
		CharacterAppearanceItemHair hair = await hairResolver.ResolveAsync(inventory.Id, cancellationToken);
		CharacterAppearanceItemLipstick lipstick = await lipstickResolver.ResolveAsync(inventory.Id, cancellationToken);
		CharacterAppearanceItemMakeup makeup = await makeupResolver.ResolveAsync(inventory.Id, cancellationToken);
		IReadOnlyList<CharacterAppearanceItemTattoo> tattoos = await tattooListResolver.ResolveAsync(
			inventory.Id,
			cancellationToken);

		return new CharacterAppearanceItems(
			beard,
			blush,
			eyebrow,
			hair,
			lipstick,
			makeup,
			tattoos);
	}
}
