using System.Net;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Registration;

/// <summary>
/// Починає реєстраційний Identity flow для сервера або Service.
/// </summary>
public sealed class StartAuthorizationRegistrationWorkflow(
	IdentityClient identityClient,
	IDataProtectionProvider dataProtectionProvider,
	IAuthFlowRepository authFlowRepository,
	JsonSerializerOptions jsonSerializerOptions)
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

		if (target == AuthFlowTarget.Server && command.SocialClubId is null)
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
			command.SocialClubId,
			command.DiscordId,
			DateTimeOffset.UtcNow);
		var protectedState = dataProtectionProvider
			.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
			.Protect(JsonSerializer.Serialize(state, jsonSerializerOptions));

		AuthFlowStartDto flow = await identityClient.StartAuthFlowAsync(
			command.ClientIpAddress,
			protectedState,
			cancellationToken);

		IdentityFlowStartResult result = new(
			target,
			null,
			new AuthFlowId(flow.FlowId),
			flow.AuthorizationUrl ?? throw new AuthorizationRegistrationUrlRequiredException(),
			flow.State ?? throw new AuthorizationRegistrationStateRequiredException());

		_ = await authFlowRepository.SaveAsync(
			new AuthFlow(
				result.FlowId,
				result.Target,
				result.IdentityUserId,
				command.SocialClubId,
				command.DiscordId,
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
	SocialClubId? SocialClubId,
	DiscordId? DiscordId,
	CorrelationId CorrelationId,
	string ClientIpAddress);
