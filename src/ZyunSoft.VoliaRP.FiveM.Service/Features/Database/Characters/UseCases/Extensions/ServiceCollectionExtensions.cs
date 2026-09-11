using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddChange()
			.AddRename()
			.AddApplyAppearanceSettings();
	}
}
