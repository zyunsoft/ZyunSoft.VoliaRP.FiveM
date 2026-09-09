namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence.Extensions;

/// <summary>
/// Реєструє persistence шаблонів інвентаря.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<InventoryTemplateStore>();

		return services;
	}
}
