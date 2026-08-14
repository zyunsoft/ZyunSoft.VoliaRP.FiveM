namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Ідентифікатор локальної сесії VoliaRP.</summary>
public readonly record struct SessionId(Guid Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString("D");
	}
}
