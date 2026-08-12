namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Надає доступ до локальних користувачів Service.
/// </summary>
public interface IUserRepository
{
	Task<User?> FindByIdAsync(
		long id,
		CancellationToken cancellationToken = default);

	Task<User?> FindByExternalIdAsync(
		Guid externalId,
		CancellationToken cancellationToken = default);

	Task<User?> FindBySocialClubIdAsync(
		string socialClubId,
		CancellationToken cancellationToken = default);

	Task<User?> FindByDiscordIdAsync(
		string discordId,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		UserData data,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		long id,
		UserData data,
		CancellationToken cancellationToken = default);

	Task<User> SaveAsync(
		User user,
		CancellationToken cancellationToken = default);
}
