namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>Локальний ідентифікатор персонажа VoliaRP.</summary>
public readonly record struct CharacterId(long Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
	}
}
