using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Контекст, що фіксує джерело та актора операції інвентаря.
/// </summary>
public readonly record struct InventoryOperationContext
{
	/// <summary>
	/// Створює контекст операції.
	/// </summary>
	/// <param name="sourceType">Тип джерела операції.</param>
	/// <param name="sourceKey">Типізований ключ сутності-джерела.</param>
	/// <param name="actorType">Тип актора.</param>
	/// <param name="actorKey">Типізований ключ сутності-актора.</param>
	public InventoryOperationContext(
		int sourceType,
		InventoryEntityKey sourceKey,
		int actorType,
		InventoryEntityKey actorKey)
	{
		if (sourceType <= 0 || actorType <= 0)
		{
			throw new InventoryOperationContextTypeInvalidException();
		}

		if (!sourceKey.IsValid || !actorKey.IsValid)
		{
			throw new InventoryOperationContextEntityKeyInvalidException();
		}

		SourceType = sourceType;
		SourceKey = sourceKey;
		ActorType = actorType;
		ActorKey = actorKey;
	}

	/// <summary>Перевіряє, що контекст не є значенням за замовчуванням.</summary>
	public void EnsureValid()
	{
		if (SourceType <= 0 || ActorType <= 0)
		{
			throw new InventoryOperationContextTypeInvalidException();
		}

		if (!SourceKey.IsValid || !ActorKey.IsValid)
		{
			throw new InventoryOperationContextEntityKeyInvalidException();
		}
	}

	/// <summary>
	/// Тип джерела операції.
	/// </summary>
	public int SourceType { get; }

	/// <summary>
	/// Типізований ключ сутності-джерела операції.
	/// </summary>
	public InventoryEntityKey SourceKey { get; }

	/// <summary>
	/// Тип актора, який виконав операцію.
	/// </summary>
	public int ActorType { get; }

	/// <summary>
	/// Типізований ключ сутності-актора.
	/// </summary>
	public InventoryEntityKey ActorKey { get; }
}
