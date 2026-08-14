namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Локальний ідентифікатор користувача VoliaRP.</summary>
public readonly record struct UserId(long Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
	}
}
