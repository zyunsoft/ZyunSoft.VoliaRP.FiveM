using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Extensions;

/// <summary>
/// Реєструє залежності фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacters(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.Configure<InventoryItemOwnershipOptions>(options =>
			options.AddOwnerType(CharacterInventoryCodes.OwnerType));

		return services
			.AddUseCases()
			.AddModules()
			.AddPersistence();
	}
}
