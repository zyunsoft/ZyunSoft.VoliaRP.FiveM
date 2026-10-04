namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip.Extensions;

/// <summary>
/// Реєструє операцію екіпірування outfit персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEquip(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterOutfitEquipOperation>();
	}
}
