using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Extensions;

/// <summary>
/// Реєструє сервіси, що працюють із database-фічами.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddDatabase(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddCharacters();
	}
}
