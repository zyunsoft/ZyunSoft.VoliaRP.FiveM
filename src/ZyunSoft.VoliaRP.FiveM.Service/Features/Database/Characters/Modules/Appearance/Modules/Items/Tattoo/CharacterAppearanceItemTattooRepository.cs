using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;

/// <summary>
/// Репозиторій typed-даних tattoo-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemTattooRepository
{
	public abstract Task<CharacterAppearanceItemTattooDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemTattooDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemTattoo> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemTattoo> SaveAsync(
		CharacterAppearanceItemTattoo appearance,
		CancellationToken cancellationToken = default);
}
