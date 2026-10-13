namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.InstallExpansion.Extensions;

/// <summary>Реєструє встановлення купленого предмета розширення рюкзака.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInstallExpansion(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterBackpackExpansionInstallOperation>();
	}
}
