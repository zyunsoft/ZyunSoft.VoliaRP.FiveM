using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Synchronization.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronization(this IServiceCollection services)
	{
		return services
	 .AddScoped<CharacterPositionsSynchronizeUseCase>()
	 .AddScoped<ISynchronizationHandler, CharacterPositionSynchronizationHandler>()
	 .AddScoped<ISynchronizationHandler, CharacterVitalsSynchronizationHandler>()
	 .AddScoped<ISynchronizationHandler, CharacterSessionSynchronizationHandler>();
	}
}
