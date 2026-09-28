using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance.Extensions;

/// <summary>
/// Реєструє інвентар зовнішності персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAppearanceInventory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.Configure<InventoryTypeOptions>(options =>
			options.Register(
				CharacterInventory.OwnerType,
				CharacterAppearanceInventory.Type,
				static (id, data) => new CharacterAppearanceInventory(id, data)));
		return services.AddScoped<CharacterAppearanceInventoryResolver>();
	}
}
