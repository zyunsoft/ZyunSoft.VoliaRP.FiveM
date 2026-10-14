using ZyunSoft.VoliaRP.FiveM.Service.Common.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Data;

/// <summary>Визначення лінзи: правила інвентаря та колір очей, який вона надає.</summary>
public sealed class LensDefinition(
	InventoryItemTemplate inventoryTemplate,
	EyeColorCode eyeColor)
{
	/// <summary>Спільні правила предмета.</summary>
	public InventoryItemTemplate InventoryTemplate { get; } =
		inventoryTemplate ?? throw new ArgumentNullException(nameof(inventoryTemplate));

	/// <summary>Колір очей, який застосовується під час носіння лінзи.</summary>
	public EyeColorCode EyeColor { get; } = eyeColor;
}
