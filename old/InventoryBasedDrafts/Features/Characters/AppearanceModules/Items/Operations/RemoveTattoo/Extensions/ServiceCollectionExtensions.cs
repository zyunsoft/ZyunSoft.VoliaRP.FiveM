using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.RemoveTattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.RemoveTattoo.Extensions;

/// <summary>
/// Реєструє зняття предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRemoveTattoo(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped(static serviceProvider => new CharacterAppearanceTattooRemoveOperation(
			serviceProvider.GetRequiredService<CharacterAppearanceItemEquipmentPolicy>(),
			serviceProvider.GetRequiredService<IInventoryItemRepository>(),
			serviceProvider.GetRequiredService<InventoryItemMoveOperation>(),
			serviceProvider.GetRequiredService<IUnitOfWork>()));
	}
}
