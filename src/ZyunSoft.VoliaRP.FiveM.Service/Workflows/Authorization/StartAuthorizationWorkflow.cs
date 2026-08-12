using System.Net;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Constants;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

/// <summary>
/// Починає адресний authorization flow для сервера або Service.
/// </summary>
public sealed class StartAuthorizationWorkflow(
	IdentityClient identityClient,
	IUserRepository userRepository,
	IDataProtectionProvider dataProtectionProvider,
	IAuthFlowRepository authFlowRepository)
{
	public async Task<IdentityFlowStartResult> ExecuteAsync(
		AuthFlowTarget target,
		AuthorizationByIdentifiersCommand command,
		CancellationToken cancellationToken = default)
	{
		if (command is null)
		{
			throw new AuthorizationCommandRequiredException();
		}

		ValidateTarget(target);

		if (string.IsNullOrWhiteSpace(command.SocialClubId))
		{
			throw new AuthorizationSocialClubIdRequiredException();
		}

		ValidateCommonArguments(command.CorrelationId, command.ClientIpAddress);

		User? localUser = await userRepository.FindBySocialClubIdAsync(command.SocialClubId, cancellationToken);
		Guid? externalId = localUser?.Data.ExternalId;
		if (externalId is null && !string.IsNullOrWhiteSpace(command.DiscordId))
		{
			UserDto? identityUser = await identityClient.FindUserByProviderAsync(
				provider: AuthenticationProviders.Discord,
				providerId: command.DiscordId.Trim(),
				cancellationToken);
			externalId = identityUser?.ExternalId;
		}

		if (externalId is null)
		{
			throw new AuthorizationUserNotFoundException();
		}

		return await CreateAuthorizationFlowAsync(
			target,
			externalId.Value,
			command.SocialClubId,
			command.DiscordId,
			command.CorrelationId,
			command.ClientIpAddress,
			cancellationToken);
	}

	public async Task<IdentityFlowStartResult> ExecuteAsync(
		AuthFlowTarget target,
		AuthorizationByNicknameCommand command,
		CancellationToken cancellationToken = default)
	{
		ValidateTarget(target);
		if (command is null)
		{
			throw new AuthorizationCommandRequiredException();
		}

		if (string.IsNullOrWhiteSpace(command.Nickname))
		{
			throw new AuthorizationNicknameRequiredException();
		}

		if (target == AuthFlowTarget.Server && string.IsNullOrWhiteSpace(command.SocialClubId))
		{
			throw new AuthorizationSocialClubIdRequiredException();
		}

		ValidateCommonArguments(command.CorrelationId, command.ClientIpAddress);

		UserDto? identityUser = await identityClient.FindUserByNicknameAsync(
			command.Nickname.Trim(),
			cancellationToken) ?? throw new AuthorizationUserNotFoundException();
		return await CreateAuthorizationFlowAsync(
			target,
			identityUser.ExternalId,
			command.SocialClubId,
			command.DiscordId,
			command.CorrelationId,
			command.ClientIpAddress,
			cancellationToken);
	}

	private static void ValidateTarget(AuthFlowTarget target)
	{
		if (!Enum.IsDefined(target))
		{
			throw new AuthorizationTargetInvalidException();
		}
	}

	private static void ValidateCommonArguments(string correlationId, string clientIpAddress)
	{
		if (string.IsNullOrWhiteSpace(correlationId))
		{
			throw new AuthorizationStateRequiredException();
		}

		if (!IPAddress.TryParse(clientIpAddress, out _))
		{
			throw new AuthorizationClientIpAddressInvalidException();
		}
	}

	private async Task<IdentityFlowStartResult> CreateAuthorizationFlowAsync(
		AuthFlowTarget target,
		Guid externalId,
		string? socialClubId,
		string? discordId,
		string correlationId,
		string clientIpAddress,
		CancellationToken cancellationToken)
	{
		AuthFlowState state = new(target, correlationId, socialClubId?.Trim(), discordId?.Trim(), DateTimeOffset.UtcNow);
		var protectedState = dataProtectionProvider
			.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
			.Protect(JsonSerializer.Serialize(state));

		AuthFlowStartDto flow = await identityClient.StartUserAuthorizationRequestByExternalIdAsync(
			externalId,
			clientIpAddress,
			protectedState,
			cancellationToken);

		IdentityFlowStartResult result = new(
			target,
			externalId,
			flow.FlowId,
			flow.AuthorizationUrl ?? throw new AuthorizationUrlRequiredException(),
			flow.State ?? throw new AuthorizationStateRequiredException());

		_ = await authFlowRepository.SaveAsync(
			new AuthFlow(
				result.FlowId,
				result.Target,
				result.ExternalUserId,
				socialClubId?.Trim(),
				discordId?.Trim(),
				correlationId,
				result.AuthorizationUrl,
				result.State,
				AuthFlowStatus.Pending,
				DateTimeOffset.UtcNow,
				DateTimeOffset.UtcNow.AddMinutes(15)),
			cancellationToken);

		return result;
	}
}

public sealed record IdentityFlowStartResult(
	AuthFlowTarget Target,
	Guid? ExternalUserId,
	Guid FlowId,
	string AuthorizationUrl,
	string State);

/// <summary>
/// Аргументи для початку авторизації користувача.
/// </summary>
public sealed record AuthorizationByIdentifiersCommand(
	string SocialClubId,
	string? DiscordId,
	string CorrelationId,
	string ClientIpAddress);

public sealed record AuthorizationByNicknameCommand(
	string Nickname,
	string SocialClubId,
	string? DiscordId,
	string CorrelationId,
	string ClientIpAddress);
