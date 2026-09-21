namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.UseCases.Apply.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApplyBeard(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterAppearanceItemApplyBeardUseCase>();
	}
}
