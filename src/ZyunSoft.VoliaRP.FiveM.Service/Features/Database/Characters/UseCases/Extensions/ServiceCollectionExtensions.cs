using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ChangeGender.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.GetList.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Items.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ResolveAppearanceItems.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.UpdatePosition.Extensions;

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
			.AddChangeGender()
			.AddRename()
			.AddApplyAppearanceSettings()
			.AddUpdatePosition()
			.AddGet()
			.AddGetList()
			.AddItems()
			.AddResolveAppearanceItems();
	}
}
