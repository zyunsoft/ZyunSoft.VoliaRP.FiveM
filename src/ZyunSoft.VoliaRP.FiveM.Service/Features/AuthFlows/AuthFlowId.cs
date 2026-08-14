namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

/// <summary>Ідентифікатор authorization flow Identity.</summary>
public readonly record struct AuthFlowId(Guid Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString("D");
	}
}
