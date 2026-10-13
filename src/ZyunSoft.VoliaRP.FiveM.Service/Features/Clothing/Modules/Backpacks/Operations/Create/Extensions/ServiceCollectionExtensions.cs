namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.Create.Extensions;

/// <summary>Реєструє створення рюкзаків і предметів розширення.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddScoped<BackpackCreateOperation>()
			.AddScoped<BackpackExpansionItemCreateOperation>();
	}
}
