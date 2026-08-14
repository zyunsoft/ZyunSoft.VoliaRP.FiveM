using System.ComponentModel.DataAnnotations;

using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.TwoFactorAuthentication;

public sealed class CreateTwoFactorAuthenticationChallengeRequest
{
	[Required]
	public Guid SessionId { get; init; }

	[Required]
	public string SessionSecret { get; init; } = string.Empty;

	[Required]
	[EnumDataType(typeof(TwoFactorAuthenticationPurpose))]
	public TwoFactorAuthenticationPurpose Purpose { get; init; }

	[Required]
	public string CorrelationId { get; init; } = string.Empty;
}

public sealed class VerifyTwoFactorAuthenticationChallengeRequest
{
	[Required]
	public Guid SessionId { get; init; }

	[Required]
	public string SessionSecret { get; init; } = string.Empty;

	[Required]
	public string CorrelationId { get; init; } = string.Empty;

	[Required]
	[RegularExpression("^[0-9]{6}$")]
	public string Code { get; init; } = string.Empty;
}

public sealed class ConsumeTwoFactorAuthenticationChallengeRequest
{
	[Required]
	public Guid SessionId { get; init; }

	[Required]
	public string SessionSecret { get; init; } = string.Empty;

	[Required]
	[EnumDataType(typeof(TwoFactorAuthenticationPurpose))]
	public TwoFactorAuthenticationPurpose Purpose { get; init; }

	[Required]
	public string CorrelationId { get; init; } = string.Empty;
}
