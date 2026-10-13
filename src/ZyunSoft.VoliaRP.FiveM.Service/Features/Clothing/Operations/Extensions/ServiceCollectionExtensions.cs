using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Create.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Extensions;

/// <summary>Реєструє операції предметів одягу.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddClothingOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCreate();
	}
}
