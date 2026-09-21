namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.UseCases.Apply.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApplyLipstick(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceItemApplyLipstickUseCase>();
	}
}
