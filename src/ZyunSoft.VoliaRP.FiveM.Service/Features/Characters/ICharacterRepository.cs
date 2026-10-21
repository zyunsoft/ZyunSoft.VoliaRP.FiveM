using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Репозиторій даних персонажів.
/// </summary>
public interface ICharacterRepository
{
	/// <summary>Знаходить персонажа-предмет за його ідентифікатором.</summary>
	Task<Character?> FindByIdAsync(
		Guid id,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Створює записи персонажа та його специфічних даних.
	/// </summary>
	Task CreateAsync(
		Character character,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає змінений стан персонажа.
	/// </summary>
	Task SaveAsync(
		Character character,
		CancellationToken cancellationToken = default);

	/// <summary>Атомарно оновлює один параметр налаштувань персонажа.</summary>
	Task<Dictionary<string, JsonElement>?> UpdateSettingAsync(
		Guid characterId,
		SettingName settingName,
		string valueJson,
		DateTimeOffset now,
		CancellationToken cancellationToken = default);

	/// <summary>Масово зберігає позиції без завантаження зовнішності та інвентарів персонажів.</summary>
	Task<IReadOnlyList<Guid>> SavePositionsAsync(
		IReadOnlyList<CharacterPositionUpdate> positions,
		DateTimeOffset now,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає інвентар персонажа та пов'язаний запис операції.</summary>
	Task SaveInventoryAsync(
		Character character,
		IReadOnlyCollection<Inventory> changedInventories,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
