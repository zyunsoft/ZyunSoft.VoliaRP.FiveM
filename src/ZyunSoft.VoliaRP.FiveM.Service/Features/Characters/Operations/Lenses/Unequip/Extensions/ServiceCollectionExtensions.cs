namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Unequip.Extensions;

/// <summary>Реєструє операцію зняття лінзи.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUnequipLens(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterLensUnequipOperation>();
	}
}
