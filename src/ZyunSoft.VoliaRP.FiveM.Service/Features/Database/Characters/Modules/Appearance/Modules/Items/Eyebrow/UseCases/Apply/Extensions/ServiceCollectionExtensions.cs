namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.UseCases.Apply.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApplyEyebrow(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceItemApplyEyebrowUseCase>();
	}
}
