using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Extensions;

/// <summary>
/// Реєструє залежності модуля предметів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCommands()
			.AddData()
			.AddPersistence()
			.AddUseCases();
	}
}
