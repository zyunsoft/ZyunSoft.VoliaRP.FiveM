namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Resolve.Extensions;

/// <summary>
/// Реєструє workflow визначення користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolve(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddScoped<UserResolveWorkflow>();
	}
}
