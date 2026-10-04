namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Presentation;

/// <summary>
/// Зовнішні ідентифікатори користувача для підключення до сервера.
/// </summary>
public sealed class UserConnectionRequest
{
	/// <summary>
	/// Ідентифікатор Cfx.re/FiveM.
	/// </summary>
	public string FiveM { get; init; } = string.Empty;

	/// <summary>
	/// Ліцензійний ідентифікатор FiveM.
	/// </summary>
	public string License { get; init; } = string.Empty;

	/// <summary>
	/// Ідентифікатор Discord.
	/// </summary>
	public string Discord { get; init; } = string.Empty;
}
