namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Ідентифікатор сесії Identity.</summary>
public readonly record struct IdentitySessionId(Guid Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString("D");
	}
}
