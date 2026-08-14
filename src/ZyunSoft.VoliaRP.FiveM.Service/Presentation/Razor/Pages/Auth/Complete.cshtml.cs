using Microsoft.AspNetCore.Mvc.RazorPages;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Completion;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Razor.Pages.Auth;

public sealed class CompleteModel(
	CompleteAuthorizationWorkflow completeAuthorizationWorkflow,
	ILogger<CompleteModel> logger) : PageModel
{
	public bool IsCompleted { get; private set; }

	public bool HasError { get; private set; }

	public string? CorrelationId { get; private set; }

	public long? UserId { get; private set; }

	public string? ErrorMessage { get; private set; }

	public async Task OnGetAsync(
		Guid flowId,
		string? state,
		bool cancelled,
		CancellationToken cancellationToken)
	{
		try
		{
			AuthorizationCompletionResult result = await completeAuthorizationWorkflow.ExecuteAsync(
				new AuthFlowId(flowId),
				state ?? string.Empty,
				cancelled,
				cancellationToken);

			IsCompleted = true;
			CorrelationId = result.State.CorrelationId.Value;
			UserId = result.User.Id.Value;
		}
		catch (Exception exception) when (IsIdentifierMismatch(exception))
		{
			logger.LogWarning(exception, "Ідентифікатори authorization flow {FlowId} не відповідають користувачу.", flowId);
			HasError = true;
			ErrorMessage = "Обліковий запис прив’язаний до інших ідентифікаторів Rockstar або Discord. Підключіться з правильного облікового запису та повторіть вхід.";
		}
		catch (Exception exception)
		{
			logger.LogError(exception, "Не вдалося завершити authorization flow {FlowId}.", flowId);
			HasError = true;
			ErrorMessage = "Авторизацію не вдалося завершити. Поверніться до гри та повторіть спробу.";
		}
	}

	private static bool IsIdentifierMismatch(Exception exception)
	{
		return exception is
			UserDataMismatchException or
			UserSocialClubIdAlreadyAssignedException or
			UserDiscordIdAlreadyAssignedException or
			AuthorizationCompletionDiscordIdMismatchException;
	}
}
