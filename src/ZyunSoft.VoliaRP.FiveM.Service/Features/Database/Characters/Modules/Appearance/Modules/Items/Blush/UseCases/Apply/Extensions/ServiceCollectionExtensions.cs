namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush.UseCases.Apply.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApplyBlush(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceItemApplyBlushUseCase>();
	}
}
