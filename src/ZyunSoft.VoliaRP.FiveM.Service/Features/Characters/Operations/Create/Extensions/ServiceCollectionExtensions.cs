namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create.Extensions;

/// <summary>
/// Реєструє операцію створення персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterCreateOperation>();
	}
}
