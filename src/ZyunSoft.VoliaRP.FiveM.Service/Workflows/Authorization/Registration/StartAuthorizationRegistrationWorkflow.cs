using System.Net;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Registration;

/// <summary>
/// Починає реєстраційний Identity flow для сервера або Service.
/// </summary>
public sealed class StartAuthorizationRegistrationWorkflow(
	IdentityClient identityClient,
	IDataProtectionProvider dataProtectionProvider,
	IAuthFlowRepository authFlowRepository)
{
	public async Task<IdentityFlowStartResult> ExecuteAsync(
		AuthFlowTarget target,
		AuthorizationRegistrationCommand command,
		CancellationToken cancellationToken = default)
	{
		if (command is null)
		{
			throw new AuthorizationRegistrationCommandRequiredException();
		}

		if (!Enum.IsDefined(target))
		{
			throw new AuthorizationRegistrationTargetInvalidException();
		}

		if (string.IsNullOrWhiteSpace(command.CorrelationId))
		{
			throw new AuthorizationRegistrationStateRequiredException();
		}

		if (target == AuthFlowTarget.Server && string.IsNullOrWhiteSpace(command.SocialClubId))
		{
			throw new AuthorizationRegistrationSocialClubIdRequiredException();
		}

		if (!IPAddress.TryParse(command.ClientIpAddress, out _))
		{
			throw new AuthorizationRegistrationClientIpAddressInvalidException();
		}

		AuthFlowState state = new(
			target,
			command.CorrelationId,
			command.SocialClubId?.Trim(),
			command.DiscordId?.Trim(),
			DateTimeOffset.UtcNow);
		var protectedState = dataProtectionProvider
			.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
			.Protect(JsonSerializer.Serialize(state));

		AuthFlowStartDto flow = await identityClient.StartAuthFlowAsync(
			command.ClientIpAddress,
			protectedState,
			cancellationToken);

		IdentityFlowStartResult result = new(
			target,
			null,
			flow.FlowId,
			flow.AuthorizationUrl ?? throw new AuthorizationRegistrationUrlRequiredException(),
			flow.State ?? throw new AuthorizationRegistrationStateRequiredException());

		_ = await authFlowRepository.SaveAsync(
			new AuthFlow(
				result.FlowId,
				result.Target,
				result.ExternalUserId,
				command.SocialClubId?.Trim(),
				command.DiscordId?.Trim(),
				command.CorrelationId,
				result.AuthorizationUrl,
				result.State,
				AuthFlowStatus.Pending,
				DateTimeOffset.UtcNow,
				DateTimeOffset.UtcNow.AddMinutes(15)),
			cancellationToken);

		return result;
	}
}

public sealed record AuthorizationRegistrationCommand(
	string? SocialClubId,
	string? DiscordId,
	string CorrelationId,
	string ClientIpAddress);
