using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Зберігає історію змін типізованих предметів зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemHistoryRepository
{
	/// <summary>
	/// Додає знімки стану предмета до операції інвентаря.
	/// </summary>
	public abstract Task AppendAsync(
		OperationId operationId,
		CharacterAppearanceItem? previous,
		CharacterAppearanceItem? current,
		CancellationToken cancellationToken = default);
}
