namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

/// <summary>Базові дані предмета інвентаря для моделей відповідей фіч.</summary>
public abstract record InventoryItemModel
{
	/// <summary>Глобально унікальний код типу предмета у відповіді.</summary>
	public const string TypeDiscriminatorPropertyName = "kind";

	/// <summary>Ідентифікатор екземпляра предмета.</summary>
	public Guid Id { get; init; }

	/// <summary>Кількість предметів у стеку.</summary>
	public int Quantity { get; init; }

	/// <summary>Вага предмета з усім його вмістом, у грамах.</summary>
	public long WeightGrams { get; init; }
}
