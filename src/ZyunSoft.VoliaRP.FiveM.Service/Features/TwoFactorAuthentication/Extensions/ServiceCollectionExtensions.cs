using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTwoFactorAuthenticationDependencies(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<TwoFactorAuthenticationOptions>()
			.Bind(configuration.GetSection(TwoFactorAuthenticationOptions.SectionName))
			.Validate(
				static options => options.ChallengeLifetime > TimeSpan.Zero,
				"Час життя 2FA challenge має бути більшим за нуль.")
			.Validate(
				static options => options.MaximumAttempts > 0,
				"Максимальна кількість спроб 2FA має бути більшою за нуль.")
			.ValidateOnStart();

		return services.AddPersistenceDependencies();
	}
}
