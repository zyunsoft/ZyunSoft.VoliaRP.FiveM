using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

/// <summary>
/// Типізований стан користувача.
/// </summary>
public sealed class UserState : State
{
	/// <summary>
	/// Створює стан користувача із набору властивостей.
	/// </summary>
	/// <param name="extensions">Розширення стану.</param>
	/// <param name="revision">Ревізія стану.</param>
	public UserState(
		IReadOnlyDictionary<string, IStateExtension> extensions,
		long revision = InitialRevision)
		: base(extensions, revision)
	{
	}

	/// <summary>
	/// Порожній стан користувача.
	/// </summary>
	public static UserState Empty => new(new Dictionary<string, IStateExtension>());
}
