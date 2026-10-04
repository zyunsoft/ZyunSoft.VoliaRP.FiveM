using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Вага в грамах, яку ядро інвентаря використовує для підрахунків.
/// </summary>
public readonly record struct InventoryWeight
{
	/// <summary>
	/// Створює значення ваги.
	/// </summary>
	/// <param name="grams">Вага у грамах.</param>
	/// <exception cref="InventoryWeightInvalidException">Вага від'ємна.</exception>
	public InventoryWeight(long grams)
	{
		if (grams < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		Grams = grams;
	}

	/// <summary>
	/// Вага у грамах.
	/// </summary>
	public long Grams { get; }

	/// <summary>
	/// Нульова вага.
	/// </summary>
	public static InventoryWeight Zero => default;

	/// <summary>
	/// Повертає вагу, помножену на коефіцієнт.
	/// </summary>
	/// <param name="factor">Невід'ємний коефіцієнт.</param>
	/// <returns>Округлене до цілого грама значення.</returns>
	/// <exception cref="InventoryWeightInvalidException">Коефіцієнт від'ємний або результат завеликий.</exception>
	public InventoryWeight ScaleBy(decimal factor)
	{
		if (factor < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		try
		{
			var scaledGrams = decimal.Round(Grams * factor, 0, MidpointRounding.AwayFromZero);
			return new InventoryWeight(decimal.ToInt64(scaledGrams));
		}
		catch (OverflowException)
		{
			throw new InventoryWeightInvalidException();
		}
	}

	/// <summary>
	/// Додає дві ваги.
	/// </summary>
	public static InventoryWeight operator +(InventoryWeight left, InventoryWeight right)
	{
		try
		{
			return new InventoryWeight(checked(left.Grams + right.Grams));
		}
		catch (OverflowException)
		{
			throw new InventoryWeightInvalidException();
		}
	}

	/// <summary>
	/// Віднімає меншу або рівну вагу від більшої.
	/// </summary>
	/// <exception cref="InventoryWeightInvalidException">Результат був би від'ємним.</exception>
	public static InventoryWeight operator -(InventoryWeight left, InventoryWeight right)
	{
		if (left.Grams < right.Grams)
		{
			throw new InventoryWeightInvalidException();
		}

		return new InventoryWeight(left.Grams - right.Grams);
	}
}
