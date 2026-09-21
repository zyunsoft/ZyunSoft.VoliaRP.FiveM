using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;

/// <summary>
/// Репозиторій typed-даних makeup-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemMakeupRepository
{
	public abstract Task<CharacterAppearanceItemMakeupDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemMakeupDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemMakeup> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemMakeup> SaveAsync(
		CharacterAppearanceItemMakeup appearance,
		CancellationToken cancellationToken = default);
}
