namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Operations.Create.Extensions;

/// <summary>Реєструє операцію створення лінзи.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<LensCreateOperation>();
	}
}
