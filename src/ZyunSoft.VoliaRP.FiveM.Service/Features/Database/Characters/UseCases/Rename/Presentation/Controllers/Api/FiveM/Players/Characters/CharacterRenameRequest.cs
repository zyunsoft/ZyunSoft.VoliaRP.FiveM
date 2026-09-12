
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename.Presentation.Controllers.Api.FiveM.Players.Characters;

/// <summary>
/// Запит перейменування персонажа.
/// </summary>
public sealed class CharacterRenameRequest
{
	public required string FirstName { get; init; }

	public required string LastName { get; init; }

	internal CharacterName ToDomain()
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(FirstName);
		ArgumentException.ThrowIfNullOrWhiteSpace(LastName);

		return new CharacterName(FirstName.Trim(), LastName.Trim());
	}
}
