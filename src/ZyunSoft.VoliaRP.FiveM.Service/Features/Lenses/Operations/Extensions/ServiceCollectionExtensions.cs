using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Operations.Create.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Operations.Extensions;

/// <summary>Реєструє операції фічі лінз.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOperations(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddCreate();
	}
}
