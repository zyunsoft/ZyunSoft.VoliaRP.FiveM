using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Репозиторій typed-даних hair-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemHairRepository
{
	public abstract Task<CharacterAppearanceItemHairDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemHairDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemHair> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemHair> SaveAsync(
		CharacterAppearanceItemHair appearance,
		CancellationToken cancellationToken = default);
}
