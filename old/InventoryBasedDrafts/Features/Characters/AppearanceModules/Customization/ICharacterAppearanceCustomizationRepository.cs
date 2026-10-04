using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization;

/// <summary>
/// Зберігає параметри зовнішності персонажів.
/// </summary>
public interface ICharacterAppearanceCustomizationRepository
{
	/// <summary>
	/// Знаходить налаштування зовнішності за ідентифікатором персонажа.
	/// </summary>
	Task<CharacterAppearanceCustomization?> FindAsync(
		InventoryItemId characterId,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає налаштування зовнішності.
	/// </summary>
	Task SaveAsync(
		CharacterAppearanceCustomization customization,
		CancellationToken cancellationToken = default);
}
