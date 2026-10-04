using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Типізований ключ сутності з одного або двох додатних числових значень.
/// </summary>
public readonly record struct InventoryEntityKey
{
	private InventoryEntityKey(long primaryValue, long secondaryValue)
	{
		if (primaryValue <= 0 || secondaryValue < 0)
		{
			throw new InventoryEntityKeyInvalidException();
		}

		PrimaryValue = primaryValue;
		SecondaryValue = secondaryValue;
	}

	/// <summary>
	/// Створює ключ з одного додатного числового ідентифікатора.
	/// </summary>
	/// <param name="id">Ідентифікатор сутності.</param>
	/// <returns>Типізований ключ власника.</returns>
	public static InventoryEntityKey FromId(long id)
	{
		return new InventoryEntityKey(id, 0);
	}

	/// <summary>
	/// Створює складений ключ із двох додатних числових значень.
	/// </summary>
	/// <param name="primaryValue">Перша частина ключа.</param>
	/// <param name="secondaryValue">Друга частина ключа.</param>
	/// <returns>Типізований складений ключ власника.</returns>
	public static InventoryEntityKey FromComposite(long primaryValue, long secondaryValue)
	{
		if (secondaryValue <= 0)
		{
			throw new InventoryEntityKeyInvalidException();
		}

		return new InventoryEntityKey(primaryValue, secondaryValue);
	}

	internal long PrimaryValue { get; }

	internal long SecondaryValue { get; }

	/// <summary>
	/// Перевіряє ключ, зокрема значення за замовчуванням, створене без виклику конструктора.
	/// </summary>
	internal bool IsValid => PrimaryValue > 0 && SecondaryValue >= 0;

	/// <summary>
	/// Повертає ID, якщо ключ містить одне додатне числове значення.
	/// </summary>
	/// <param name="id">ID або перше значення складеного ключа.</param>
	/// <returns><see langword="true"/>, якщо ключ є коректним простим ID.</returns>
	internal bool TryGetSingleId(out long id)
	{
		if (!IsValid || SecondaryValue != 0)
		{
			id = default;
			return false;
		}

		id = PrimaryValue;
		return true;
	}
}
