using System.Net;
using System.Text.Json;

using Microsoft.AspNetCore.DataProtection;

using ZyunSoft.Identity.ApiClient;
using ZyunSoft.Identity.ApiClient.Contracts.Constants;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

/// <summary>
/// Починає адресний authorization flow для сервера або Service.
/// </summary>
public sealed class StartAuthorizationWorkflow(
	IdentityClient identityClient,
	IUserRepository userRepository,
	IDataProtectionProvider dataProtectionProvider,
	IAuthFlowRepository authFlowRepository,
	JsonSerializerOptions jsonSerializerOptions)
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

		ValidateCommonArguments(command.CorrelationId, command.ClientIpAddress);

		User? localUser = await userRepository.FindBySocialClubIdAsync(command.SocialClubId, cancellationToken);
		IdentityUserId? identityUserId = localUser?.Data.IdentityUserId;
		if (identityUserId is null && command.DiscordId is not null)
		{
			UserDto? identityUser = await identityClient.FindUserByProviderAsync(
				provider: AuthenticationProviders.Discord,
				providerId: command.DiscordId.Value.Value,
				cancellationToken);
			identityUserId = identityUser is null ? null : new IdentityUserId(identityUser.ExternalId);
		}

		if (identityUserId is null)
		{
			throw new AuthorizationUserNotFoundException();
		}

		return await CreateAuthorizationFlowAsync(
			target,
			identityUserId.Value,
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

		ValidateCommonArguments(command.CorrelationId, command.ClientIpAddress);

		UserDto? identityUser = await identityClient.FindUserByNicknameAsync(
			command.Nickname.Trim(),
			cancellationToken) ?? throw new AuthorizationUserNotFoundException();
		IdentityUserId identityUserId = new(identityUser.ExternalId);
		User? linkedUser = await userRepository.FindByIdentityUserIdAsync(identityUserId, cancellationToken);
		var socialClubMismatch = linkedUser?.Data.SocialClubId is not null
			&& linkedUser.Data.SocialClubId != command.SocialClubId;
		var discordMismatch = linkedUser is not null
			&& command.DiscordId is not null
			&& linkedUser.Data.DiscordId != command.DiscordId.Value;
		var noMatchingIdentifier = linkedUser is not null
			&& linkedUser.Data.SocialClubId is null
			&& (command.DiscordId is null || linkedUser.Data.DiscordId != command.DiscordId.Value);
		if (linkedUser is null || socialClubMismatch || discordMismatch || noMatchingIdentifier)
		{
			throw new AuthorizationIdentifiersNotLinkedException();
		}

		return await CreateAuthorizationFlowAsync(
			target,
			identityUserId,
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

	private static void ValidateCommonArguments(CorrelationId correlationId, string clientIpAddress)
	{
		if (string.IsNullOrWhiteSpace(correlationId.Value))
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
		IdentityUserId identityUserId,
		SocialClubId? socialClubId,
		DiscordId? discordId,
		CorrelationId correlationId,
		string clientIpAddress,
		CancellationToken cancellationToken)
	{
		AuthFlowState state = new(target, correlationId, socialClubId, discordId, DateTimeOffset.UtcNow);
		var protectedState = dataProtectionProvider
			.CreateProtector(AuthFlowConstants.StateProtectionPurpose)
			.Protect(JsonSerializer.Serialize(state, jsonSerializerOptions));

		AuthFlowStartDto flow = await identityClient.StartUserAuthorizationRequestByExternalIdAsync(
			identityUserId.Value,
			clientIpAddress,
			protectedState,
			cancellationToken);

		IdentityFlowStartResult result = new(
			target,
			identityUserId,
			new AuthFlowId(flow.FlowId),
			flow.AuthorizationUrl ?? throw new AuthorizationUrlRequiredException(),
			flow.State ?? throw new AuthorizationStateRequiredException());

		_ = await authFlowRepository.SaveAsync(
			new AuthFlow(
				result.FlowId,
				result.Target,
				result.IdentityUserId,
				socialClubId,
				discordId,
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
	IdentityUserId? IdentityUserId,
	AuthFlowId FlowId,
	string AuthorizationUrl,
	string State);

/// <summary>
/// Аргументи для початку авторизації користувача.
/// </summary>
public sealed record AuthorizationByIdentifiersCommand(
	SocialClubId SocialClubId,
	DiscordId? DiscordId,
	CorrelationId CorrelationId,
	string ClientIpAddress);

public sealed record AuthorizationByNicknameCommand(
	string Nickname,
	SocialClubId SocialClubId,
	DiscordId? DiscordId,
	CorrelationId CorrelationId,
	string ClientIpAddress);
