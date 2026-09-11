namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename.Extensions;

/// <summary>
/// Реєструє use case перейменування персонажа.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRename(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<CharacterRenameUseCase>();
		return services;
	}
}
