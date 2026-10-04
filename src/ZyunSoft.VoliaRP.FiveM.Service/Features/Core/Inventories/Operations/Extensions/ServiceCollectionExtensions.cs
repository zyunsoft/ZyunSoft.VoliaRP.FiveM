using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Create.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Extensions;

/// <summary>Реєструє базові операції інвентаря.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCreate();
	}
}
