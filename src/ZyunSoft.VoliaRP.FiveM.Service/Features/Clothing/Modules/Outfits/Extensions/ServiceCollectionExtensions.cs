using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Models.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Extensions;

/// <summary>Реєструє залежності підмодуля аутфітів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddOutfits(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModels()
			.AddPersistence()
			.AddOperations();
	}
}
