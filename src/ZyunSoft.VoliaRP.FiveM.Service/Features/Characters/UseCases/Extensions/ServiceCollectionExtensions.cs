using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ReopenCreation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdateSetting.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		return services
			.AddSynchronization()
			.AddSaveAppearance()
			.AddUpdateSetting()
			.AddChangeGender()
			.AddCompleteCreation()
			.AddReopenCreation();
	}
}
