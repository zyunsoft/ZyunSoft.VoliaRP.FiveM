using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Посилання на сутність-джерело або актора операції інвентаря.
/// </summary>
public readonly record struct InventoryEntityReference
{
	/// <summary>Створює посилання на сутність за її GUID.</summary>
	/// <param name="type">Глобальний код типу сутності.</param>
	/// <param name="id">GUID сутності.</param>
	public InventoryEntityReference(short type, Guid id)
	{
		Type = type;
		Id = id;
		EnsureValid();
	}

	/// <summary>Тип сутності.</summary>
	public short Type { get; }

	/// <summary>GUID сутності.</summary>
	public Guid Id { get; }

	/// <summary>Перевіряє, що посилання не є значенням за замовчуванням.</summary>
	public void EnsureValid()
	{
		if (Type <= 0 || Id == Guid.Empty)
		{
			throw new InventoryOperationContextInvalidException();
		}
	}
}
