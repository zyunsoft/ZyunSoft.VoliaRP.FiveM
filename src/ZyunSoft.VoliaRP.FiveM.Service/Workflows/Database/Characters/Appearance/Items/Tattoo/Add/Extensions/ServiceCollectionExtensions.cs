namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Add.Extensions;

/// <summary>
/// Реєструє workflow додавання татуювань.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAdd(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooAddWorkflow>();

		return services;
	}
}
