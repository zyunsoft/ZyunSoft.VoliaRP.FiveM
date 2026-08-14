namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

/// <summary>Публічний ідентифікатор користувача Identity.</summary>
public readonly record struct IdentityUserId(Guid Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString("D");
	}
}
