using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Models.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Extensions;

/// <summary>Реєструє залежності підмодуля рюкзаків.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddClothingBackpacks(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModels()
			.AddPersistence()
			.AddOperations();
	}
}
