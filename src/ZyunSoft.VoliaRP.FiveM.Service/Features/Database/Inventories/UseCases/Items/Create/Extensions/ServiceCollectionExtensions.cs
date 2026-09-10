using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create.Extensions;

/// <summary>
/// Реєструє use case створення предмета інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped(serviceProvider =>
			new InventoryItemCreateUseCase(
				serviceProvider.GetRequiredService<InventoryItemRepository>(),
				serviceProvider.GetRequiredService<InventoryItemDefinitionStore>(),
				serviceProvider.GetRequiredService<InventoryRepository>(),
				serviceProvider.GetRequiredService<IUnitOfWork>(),
				serviceProvider.GetRequiredService<InventoryOperationRepository>()));

		return services;
	}
}
