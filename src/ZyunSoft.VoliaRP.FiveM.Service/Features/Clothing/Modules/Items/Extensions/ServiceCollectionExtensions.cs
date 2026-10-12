using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Extensions;

/// <summary>Реєструє залежності підмодуля предметів одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddPersistence()
			.AddOperations();
	}
}
