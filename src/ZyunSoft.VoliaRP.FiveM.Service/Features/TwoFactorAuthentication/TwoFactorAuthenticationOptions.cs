namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

/// <summary>Налаштування короткочасних 2FA challenge.</summary>
public sealed class TwoFactorAuthenticationOptions
{
	/// <summary>Назва секції конфігурації.</summary>
	public const string SectionName = "TwoFactorAuthentication";

	/// <summary>Час життя challenge.</summary>
	public TimeSpan ChallengeLifetime { get; init; } = TimeSpan.FromMinutes(5);

	/// <summary>Максимальна кількість невдалих перевірок.</summary>
	public int MaximumAttempts { get; init; } = 5;
}
