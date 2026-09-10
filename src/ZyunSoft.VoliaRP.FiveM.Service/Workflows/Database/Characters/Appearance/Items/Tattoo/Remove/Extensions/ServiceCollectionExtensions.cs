namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Remove.Extensions;

/// <summary>
/// Реєструє workflow видалення татуювань.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRemove(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooRemoveWorkflow>();

		return services;
	}
}
