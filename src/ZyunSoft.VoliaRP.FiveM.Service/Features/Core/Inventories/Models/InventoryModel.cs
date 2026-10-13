namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

/// <summary>Базові дані інвентаря для моделей відповідей фіч.</summary>
public abstract record InventoryModel
{
	/// <summary>Загальна вага предметів у слотах, у грамах.</summary>
	public long WeightGrams { get; init; }

	/// <summary>Максимальна вага вмісту або <see langword="null"/>, якщо обмеження немає.</summary>
	public long? MaximumWeightGrams { get; init; }

}
