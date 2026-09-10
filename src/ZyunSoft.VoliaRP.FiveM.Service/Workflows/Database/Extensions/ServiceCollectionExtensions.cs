using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Users.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Extensions;

/// <summary>
/// Компонує workflow-и, що працюють із database-фічами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDatabase(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCharacters()
			.AddUsers();
	}
}
