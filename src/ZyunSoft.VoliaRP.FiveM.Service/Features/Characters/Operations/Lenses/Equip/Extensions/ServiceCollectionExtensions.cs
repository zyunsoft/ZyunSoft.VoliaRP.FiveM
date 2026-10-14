namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Equip.Extensions;

/// <summary>Реєструє операцію екіпірування лінзи.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEquipLens(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<CharacterLensEquipOperation>();
	}
}
