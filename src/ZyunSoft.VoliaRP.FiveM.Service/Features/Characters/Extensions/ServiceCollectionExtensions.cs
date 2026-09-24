using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Extensions;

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
			.AddResolvers()
			.AddModules()
			.AddPersistence();
	}
}
