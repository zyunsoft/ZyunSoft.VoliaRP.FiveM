using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Models.Extensions;

/// <summary>Реєструє модель предмета лінзи.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModels(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddInventoryItemModel<Lens, LensModel>(
			"lens",
			static (lens, _) => LensModel.FromDomain(lens));
	}
}
