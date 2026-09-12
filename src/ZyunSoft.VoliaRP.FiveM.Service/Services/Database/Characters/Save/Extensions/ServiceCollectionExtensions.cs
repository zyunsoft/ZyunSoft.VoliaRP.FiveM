namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Save.Extensions;

/// <summary>
/// Реєструє сервіси збереження персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSave(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterSaveService>();
	}
}
