namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply.Extensions;

/// <summary>
/// Реєструє workflow застосування предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApply(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemApplyBeardWorkflow>();
		_ = services.AddScoped<CharacterAppearanceItemApplyBlushWorkflow>();
		_ = services.AddScoped<CharacterAppearanceItemApplyEyebrowWorkflow>();
		_ = services.AddScoped<CharacterAppearanceItemApplyHairWorkflow>();
		_ = services.AddScoped<CharacterAppearanceItemApplyLipstickWorkflow>();
		_ = services.AddScoped<CharacterAppearanceItemApplyMakeupWorkflow>();

		return services;
	}
}
