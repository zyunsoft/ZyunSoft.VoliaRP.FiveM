namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove.Extensions;

/// <summary>
/// Реєструє use case видалення татуювань.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRemove(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterAppearanceItemTattooRemoveUseCase>();

		return services;
	}
}
