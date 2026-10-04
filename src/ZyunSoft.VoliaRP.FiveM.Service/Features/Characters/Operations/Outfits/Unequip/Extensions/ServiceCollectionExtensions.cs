namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Unequip.Extensions;

/// <summary>Реєструє операцію зняття outfit з персонажа.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUnequip(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterOutfitUnequipOperation>();
	}
}
