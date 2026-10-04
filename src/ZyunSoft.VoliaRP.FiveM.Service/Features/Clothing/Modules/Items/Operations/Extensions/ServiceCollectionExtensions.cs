using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Create.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Extensions;

/// <summary>
/// Реєструє операції окремих предметів одягу.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCreate();
	}
}
