using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Фіксує дію, її джерело та актора для запису в історію інвентаря.
/// </summary>
public readonly record struct InventoryOperationContext
{
	/// <summary>Створює контекст операції.</summary>
	/// <param name="type">Код дії.</param>
	/// <param name="source">Сутність або функція, що стала джерелом дії.</param>
	/// <param name="actor">Сутність, від імені якої виконано дію.</param>
	public InventoryOperationContext(
		short type,
		InventoryEntityReference source,
		InventoryEntityReference actor)
	{
		Type = type;
		Source = source;
		Actor = actor;
		EnsureValid();
	}

	/// <summary>Код дії.</summary>
	public short Type { get; }

	/// <summary>Сутність або функція, що стала джерелом дії.</summary>
	public InventoryEntityReference Source { get; }

	/// <summary>Сутність, від імені якої виконано дію.</summary>
	public InventoryEntityReference Actor { get; }

	/// <summary>Перевіряє, що контекст не є значенням за замовчуванням.</summary>
	public void EnsureValid()
	{
		if (Type <= 0)
		{
			throw new InventoryOperationContextInvalidException();
		}

		Source.EnsureValid();
		Actor.EnsureValid();
	}
}
