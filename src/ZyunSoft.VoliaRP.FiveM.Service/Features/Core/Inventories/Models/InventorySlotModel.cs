namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

/// <summary>Базова модель слота з предметом, тип якого визначає фіча.</summary>
/// <typeparam name="TItemModel">Модель предмета, задана фічею.</typeparam>
public abstract record InventorySlotModel<TItemModel>
	where TItemModel : InventoryItemModel
{
	/// <summary>Номер слота у батьківському інвентарі.</summary>
	public int Slot { get; init; }

	/// <summary>Предмет у слоті або <see langword="null"/>, якщо слот вільний.</summary>
	public TItemModel? Item { get; init; }
}
