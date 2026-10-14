using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Models;

/// <summary>Модель предмета одягу в інвентарі.</summary>
public sealed record ClothingInventoryItemModel : InventoryItemModel
{
	public string Code { get; init; } = string.Empty;

	public short ClothingType { get; init; }

	internal static ClothingInventoryItemModel FromDomain(Clothing clothing)
	{
		ArgumentNullException.ThrowIfNull(clothing);

		return new ClothingInventoryItemModel
		{
			Code = clothing.Code.Value,
			ClothingType = (short)clothing.Type
		};
	}
}
