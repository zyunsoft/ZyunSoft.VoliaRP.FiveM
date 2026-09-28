using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdatePosition.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddCreate()
			.AddChangeGender()
			.AddRename()
			.AddApplyAppearanceSettings()
			.AddUpdatePosition();
	}
}
