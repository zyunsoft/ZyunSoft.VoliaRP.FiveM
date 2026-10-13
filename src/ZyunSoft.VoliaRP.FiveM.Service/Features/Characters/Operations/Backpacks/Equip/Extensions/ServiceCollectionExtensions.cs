namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.Equip.Extensions;

/// <summary>Реєструє операцію екіпірування рюкзака.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEquip(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterBackpackEquipOperation>();
	}
}
