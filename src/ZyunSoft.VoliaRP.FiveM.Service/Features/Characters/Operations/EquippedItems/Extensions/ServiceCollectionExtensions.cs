namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.EquippedItems.Extensions;

/// <summary>Реєструє операції екіпірування та зняття предмета.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddEquippedItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddScoped<CharacterEquippedItemEquipOperation>()
			.AddScoped<CharacterEquippedItemUnequipOperation>();
	}
}
