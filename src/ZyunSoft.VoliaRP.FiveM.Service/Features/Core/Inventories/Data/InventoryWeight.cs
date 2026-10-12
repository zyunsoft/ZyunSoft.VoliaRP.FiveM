using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Вага в грамах.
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
	/// Віднімає одну вагу від іншої.
	/// </summary>
	public static InventoryWeight operator -(InventoryWeight left, InventoryWeight right)
	{
		if (right.Grams > left.Grams)
		{
			throw new InventoryWeightInvalidException();
		}

		return new InventoryWeight(left.Grams - right.Grams);
	}

	/// <summary>Множить вагу одиничного предмета на кількість.</summary>
	public static InventoryWeight operator *(InventoryWeight weight, int quantity)
	{
		if (quantity < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		try
		{
			return new InventoryWeight(checked(weight.Grams * quantity));
		}
		catch (OverflowException)
		{
			throw new InventoryWeightInvalidException();
		}
	}
}
