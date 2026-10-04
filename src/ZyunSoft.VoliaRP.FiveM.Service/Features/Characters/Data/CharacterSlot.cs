namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Одна з трьох позицій персонажа у списку користувача.
/// </summary>
public sealed record CharacterSlot
{
	private CharacterSlot(short value)
	{
		Value = value;
	}

	/// <summary>
	/// Перша позиція.
	/// </summary>
	public static CharacterSlot First { get; } = new(1);

	/// <summary>
	/// Друга позиція.
	/// </summary>
	public static CharacterSlot Second { get; } = new(2);

	/// <summary>
	/// Третя позиція.
	/// </summary>
	public static CharacterSlot Third { get; } = new(3);

	/// <summary>
	/// Номер позиції.
	/// </summary>
	public short Value { get; }
}
