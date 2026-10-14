using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Models.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Extensions;

/// <summary>Реєструє залежності фічі лінз.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddLenses(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModels()
			.AddPersistence()
			.AddOperations();
	}
}
