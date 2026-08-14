
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
/// <summary>
/// Надає доступ до локальних користувачів Service.
/// </summary>
public interface IUserRepository
{
	Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default);

	Task<User?> FindByIdentityUserIdAsync(
		IdentityUserId identityUserId,
		CancellationToken cancellationToken = default);

	Task<User?> FindBySocialClubIdAsync(
		SocialClubId socialClubId,
		CancellationToken cancellationToken = default);

	Task<User?> FindByDiscordIdAsync(
		DiscordId discordId,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		UserData data,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		UserId id,
		UserData data,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		User user,
		CancellationToken cancellationToken = default);
}
