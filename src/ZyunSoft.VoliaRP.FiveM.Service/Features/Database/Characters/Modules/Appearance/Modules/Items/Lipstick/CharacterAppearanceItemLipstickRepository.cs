using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick;

/// <summary>
/// Репозиторій typed-даних lipstick-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemLipstickRepository
{
	public abstract Task<CharacterAppearanceItemLipstickDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemLipstickDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemLipstick> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemLipstick> SaveAsync(
		CharacterAppearanceItemLipstick appearance,
		CancellationToken cancellationToken = default);
}
