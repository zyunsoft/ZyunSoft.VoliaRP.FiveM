namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterCreateUseCase>();
	}
}
