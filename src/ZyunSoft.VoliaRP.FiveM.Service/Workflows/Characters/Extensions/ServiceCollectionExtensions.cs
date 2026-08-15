namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacterWorkflowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.AddTransient<FinalizeCharacterDraftWorkflow>();
		_ = services.AddTransient<GetCharacterSelectionWorkflow>();
		_ = services.AddTransient<StartCharacterDraftWorkflow>();
		_ = services.AddTransient<UpdateCharacterDraftWorkflow>();
		_ = services.AddTransient<RestartCharacterDraftWorkflow>();
		return services;
	}
}
